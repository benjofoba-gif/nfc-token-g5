import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/validators.dart';
import '../../models/token_model.dart';
import '../../models/token_template_model.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../widgets/cube_illustration.dart';
import 'template_picker_screen.dart';

/// Module 1 — create a new token via a richly styled dark form.
class CreateTokenScreen extends StatefulWidget {
  const CreateTokenScreen({super.key});

  @override
  State<CreateTokenScreen> createState() => _CreateTokenScreenState();
}

class _CreateTokenScreenState extends State<CreateTokenScreen> {
  final _formKey = GlobalKey<FormState>();
  final _valueCtrl = TextEditingController();
  final _metaCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();

  TokenType _type = TokenType.voucher;
  String _currency = 'USD';
  DateTime? _expiry;
  bool _oneTime = false;
  final List<String> _tags = [];
  String _colorName = 'Purple';
  String? _templateName;

  @override
  void initState() {
    super.initState();
    _currency =
        context.read<ProfileProvider>().profile?.preferredCurrency ?? 'USD';
  }

  @override
  void dispose() {
    _valueCtrl.dispose();
    _metaCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  void _applyTemplate(TokenTemplate t) {
    setState(() {
      _type = t.type;
      _valueCtrl.text = t.value.toStringAsFixed(2);
      _currency = t.currency;
      _metaCtrl.text = t.metadata ?? '';
      _templateName = t.name;
      if (t.colorHex != null) {
        _colorName = AppColors.tokenSkins.entries
            .firstWhere(
                (e) => AppColors.toHex(e.value) == t.colorHex!.toUpperCase(),
                orElse: () => const MapEntry('Purple', AppColors.primary))
            .key;
      }
    });
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now.add(const Duration(days: 30)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  void _addTag() {
    final tag = _tagCtrl.text.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() => _tags.add(tag));
    }
    _tagCtrl.clear();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    final value = double.parse(_valueCtrl.text.trim());
    await context.read<TokenProvider>().createToken(
          type: _type,
          value: value,
          currency: _currency,
          metadata: _metaCtrl.text.trim().isEmpty ? null : _metaCtrl.text.trim(),
          expiresAt: _expiry,
          isOneTimeUse: _oneTime,
          templateName: _templateName,
          tags: List<String>.from(_tags),
          colorHex: AppColors.toHex(AppColors.tokenSkins[_colorName]!),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Token created successfully ✓'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create Token'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final t = await Navigator.of(context).push<TokenTemplate>(
                MaterialPageRoute(
                    builder: (_) => const TemplatePickerScreen()),
              );
              if (t != null) _applyTemplate(t);
            },
            icon: const Icon(Icons.dashboard_customize_outlined, size: 18),
            label: const Text('Use Template'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.md),
          children: [
            const Center(child: CubeIllustration(size: 130)),
            const Divider(color: AppColors.border, height: AppDimens.xl),
            _label('Token Type'),
            DropdownButtonFormField<TokenType>(
              initialValue: _type,
              dropdownColor: AppColors.surface,
              items: TokenType.values
                  .map((t) => DropdownMenuItem(
                        value: t,
                        child: Text('${t.emoji}  ${t.label}'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: AppDimens.md),
            _label('Value'),
            TextFormField(
              controller: _valueCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              validator: Validators.tokenValue,
              decoration: InputDecoration(
                hintText: '0.00',
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: AppDimens.sm),
                  child: _currencyButton(),
                ),
              ),
            ),
            const SizedBox(height: AppDimens.md),
            _label('Expiry Date'),
            _expiryField(),
            const SizedBox(height: AppDimens.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _oneTime,
              activeThumbColor: AppColors.primary,
              title: const Text('One-time use only'),
              subtitle: const Text(
                  'Token is marked used after the first successful transfer.'),
              onChanged: (v) => setState(() => _oneTime = v),
            ),
            const SizedBox(height: AppDimens.sm),
            _label('Description'),
            TextFormField(
              controller: _metaCtrl,
              maxLines: 3,
              maxLength: 200,
              validator: Validators.metadata,
              decoration:
                  const InputDecoration(hintText: 'Optional note (max 200)'),
            ),
            _label('Tags'),
            TextField(
              controller: _tagCtrl,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addTag(),
              decoration: InputDecoration(
                hintText: 'Type a tag and press enter',
                suffixIcon: IconButton(
                    onPressed: _addTag, icon: const Icon(Icons.add)),
              ),
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: AppDimens.sm),
              Wrap(
                spacing: 8,
                children: _tags
                    .map((t) => Chip(
                          label: Text('#$t'),
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.25),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () => setState(() => _tags.remove(t)),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: AppDimens.md),
            _label('Card Color'),
            _colorPicker(),
            const SizedBox(height: AppDimens.xl),
            ElevatedButton(
              onPressed: _create,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Create Token'),
                  SizedBox(width: AppDimens.sm),
                  Icon(Icons.add, size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.xs, top: AppDimens.xs),
        child: Text(text,
            style: const TextStyle(
                color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
      );

  Widget _currencyButton() {
    return PopupMenuButton<String>(
      onSelected: (v) => setState(() => _currency = v),
      itemBuilder: (_) => CurrencyFormatter.supported
          .map((c) => PopupMenuItem(value: c, child: Text(c)))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_currency,
              style: const TextStyle(
                  color: AppColors.primaryLight, fontWeight: FontWeight.w700)),
          const Icon(Icons.arrow_drop_down, color: AppColors.primaryLight),
        ]),
      ),
    );
  }

  Widget _expiryField() {
    return InkWell(
      onTap: _pickExpiry,
      borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
      child: Container(
        height: AppDimens.fieldHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: AppColors.textSecondary),
            const SizedBox(width: AppDimens.sm),
            Text(
              _expiry == null ? 'No expiry' : DateFormatter.date(_expiry!),
              style: TextStyle(
                  color: _expiry == null
                      ? AppColors.textSecondary
                      : AppColors.textPrimary),
            ),
            const Spacer(),
            if (_expiry != null)
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() => _expiry = null),
              ),
          ],
        ),
      ),
    );
  }

  Widget _colorPicker() {
    return Row(
      children: AppColors.tokenSkins.entries.map((e) {
        final selected = e.key == _colorName;
        return GestureDetector(
          onTap: () => setState(() => _colorName = e.key),
          child: Container(
            margin: const EdgeInsets.only(right: AppDimens.sm),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: e.value,
              shape: BoxShape.circle,
              border: Border.all(
                  color: selected ? Colors.white : Colors.transparent,
                  width: 3),
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        );
      }).toList(),
    );
  }
}
