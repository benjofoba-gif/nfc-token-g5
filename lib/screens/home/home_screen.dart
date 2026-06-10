import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../models/token_model.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/token_card.dart';
import '../create/create_token_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../transfer/transfer_hub_screen.dart';
import '../transfer/transfer_confirm_screen.dart';
import 'qr_share_sheet.dart';

/// Main navigation shell with a finance-inspired dashboard and clean tabs.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TokenProvider>().load();
      context.read<HistoryProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      _DashboardTab(),
      TransferHubScreen(),
      HistoryScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateTokenScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Nouveau jeton'),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        height: 74,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Portefeuille',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            selectedIcon: Icon(Icons.swap_horiz_outlined),
            label: 'Transfert',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_toggle_off),
            selectedIcon: Icon(Icons.history),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final tokens = context.watch<TokenProvider>();
    final name = profile?.displayName ?? 'Utilisateur';
    final balance = tokens.tokens.fold<double>(0, (sum, token) => sum + token.value);
    final active = tokens.tokens.where((token) => !token.isExpired).length;
    final pending = tokens.tokens.where((token) => token.isOneTimeUse && !token.isUsed).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.md),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppDimens.lg),
                Text('Bonjour, $name', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: AppDimens.xs),
                Text(
                  'Gérez vos jetons comme un portefeuille intelligent.',
                  style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppDimens.xl),
                Row(
                  children: [
                    Expanded(child: _metricCard(context, 'Solde', balance, '€')),
                    const SizedBox(width: AppDimens.md),
                    Expanded(child: _metricCard(context, 'Actifs', active.toDouble(), null, suffix: ' jetons')),
                  ],
                ),
                const SizedBox(height: AppDimens.md),
                Row(
                  children: [
                    Expanded(child: _metricCard(context, 'En attente', pending.toDouble(), null, suffix: ' transferts', accent: AppColors.warning)),
                    const SizedBox(width: AppDimens.md),
                    Expanded(child: _metricCard(context, 'Rendement', 8.6, '%', accent: AppColors.success, positive: true)),
                  ],
                ),
                const SizedBox(height: AppDimens.xl),
                Text('Actions rapides', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppDimens.sm),
                Row(
                  children: [
                    Expanded(child: _quickAction(context, Icons.send, 'Envoyer', () => _navigateTransfer(context))),
                    const SizedBox(width: AppDimens.sm),
                    Expanded(child: _quickAction(context, Icons.nfc, 'Recevoir', () => _navigateTransfer(context))),
                    const SizedBox(width: AppDimens.sm),
                    Expanded(child: _quickAction(context, Icons.add_circle, 'Créer', () => _navigateCreate(context))),
                  ],
                ),
                const SizedBox(height: AppDimens.xl),
                Text('Vos jetons', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppDimens.sm),
              ],
            ),
          ),
          if (tokens.loading)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (tokens.tokens.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Aucun jeton disponible',
                subtitle: 'Créez un jeton pour commencer à gérer votre portefeuille.',
                action: ElevatedButton.icon(
                  onPressed: () => _navigateCreate(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Créer un jeton'),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final token = tokens.tokens[index];
                  return TokenCard(
                    token: token,
                    onTap: () => _navigateTransfer(context, token: token),
                    onTransfer: () => _navigateTransfer(context, token: token),
                    onShareQr: () => _navigateShare(context, token),
                    onDelete: () => _confirmDelete(context, token),
                  );
                },
                childCount: tokens.tokens.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppDimens.xxl)),
        ],
      ),
    );
  }

  Widget _metricCard(BuildContext context, String title, double value, String? unit,
      {Color accent = AppColors.primary, bool positive = false, String suffix = ''}) {
    final formattedValue = unit == '%'
        ? '${value.toStringAsFixed(1)}%'
        : value == value.roundToDouble()
            ? '${value.toInt()}$suffix'
            : '${value.toStringAsFixed(2)}$suffix';

    return Container(
      padding: const EdgeInsets.all(AppDimens.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppDimens.sm),
          Text(formattedValue,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium!
                  .copyWith(color: accent, fontWeight: FontWeight.w800)),
          if (unit == '%') ...[
            const SizedBox(height: AppDimens.xs),
            Text(positive ? 'Rendement positif' : 'Rendement',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }

  Widget _quickAction(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppDimens.md),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 26),
            const SizedBox(height: AppDimens.sm),
            Text(label, style: Theme.of(context).textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _navigateCreate(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateTokenScreen()),
    );
  }

  void _navigateTransfer(BuildContext context, {Token? token}) {
    if (token == null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransferHubScreen()));
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TransferConfirmScreen(token: token)),
      );
    }
  }

  void _navigateShare(BuildContext context, Token token) {
    showQrShareSheet(context, token);
  }

  Future<void> _confirmDelete(BuildContext context, Token token) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce jeton ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<TokenProvider>().deleteToken(token.id);
    }
  }
}
