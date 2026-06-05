import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/dimensions.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/validators.dart';
import '../../providers/profile_provider.dart';

/// Edit the display name, preferred currency and language.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late String _currency;
  late String _language;

  @override
  void initState() {
    super.initState();
    final p = context.read<ProfileProvider>().profile!;
    _nameCtrl = TextEditingController(text: p.displayName);
    _currency = p.preferredCurrency;
    _language = p.language;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<ProfileProvider>();
    final updated = provider.profile!.copyWith(
      displayName: _nameCtrl.text.trim(),
      preferredCurrency: _currency,
      language: _language,
    );
    await provider.updateProfile(updated);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.md),
          children: [
            TextFormField(
              controller: _nameCtrl,
              validator: Validators.displayName,
              decoration: const InputDecoration(labelText: 'Display Name'),
            ),
            const SizedBox(height: AppDimens.md),
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration:
                  const InputDecoration(labelText: 'Preferred Currency'),
              items: CurrencyFormatter.supported
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _currency = v ?? _currency),
            ),
            const SizedBox(height: AppDimens.md),
            DropdownButtonFormField<String>(
              initialValue: _language,
              decoration: const InputDecoration(labelText: 'Language'),
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'fr', child: Text('Français')),
              ],
              onChanged: (v) => setState(() => _language = v ?? _language),
            ),
            const SizedBox(height: AppDimens.xl),
            ElevatedButton(
                onPressed: _save, child: const Text('Save Changes')),
          ],
        ),
      ),
    );
  }
}
