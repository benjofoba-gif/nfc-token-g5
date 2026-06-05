import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../models/token_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/token_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/token_card.dart';
import '../analytics/analytics_screen.dart';
import '../create/create_token_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../transfer/transfer_hub_screen.dart';
import '../transfer/transfer_confirm_screen.dart';
import 'qr_share_sheet.dart';

/// Bottom-navigation shell hosting the app's primary tabs.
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
    // Load data once the shell mounts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TokenProvider>().load();
      context.read<HistoryProvider>().load();
      context.read<AnalyticsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      _TokensTab(),
      TransferHubScreen(),
      HistoryScreen(),
      AnalyticsScreen(),
      ProfileScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Tokens'),
          NavigationDestination(
              icon: Icon(Icons.nfc_outlined),
              selectedIcon: Icon(Icons.nfc),
              label: 'Transfer'),
          NavigationDestination(
              icon: Icon(Icons.history),
              selectedIcon: Icon(Icons.history),
              label: 'History'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Stats'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}

/// Tab listing all created tokens with create / transfer / share actions.
class _TokensTab extends StatelessWidget {
  const _TokensTab();

  @override
  Widget build(BuildContext context) {
    final tokens = context.watch<TokenProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tokens'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Create token',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateTokenScreen()),
            ),
          ),
        ],
      ),
      body: tokens.loading
          ? const Center(child: CircularProgressIndicator())
          : tokens.tokens.isEmpty
              ? EmptyState(
                  icon: Icons.token,
                  title: 'No tokens yet',
                  subtitle: 'Create your first token to get started.',
                  action: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const CreateTokenScreen()),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Create your first token'),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => context.read<TokenProvider>().load(),
                  child: ListView(
                    padding: const EdgeInsets.all(AppDimens.md),
                    children: tokens.tokens
                        .map((t) => TokenCard(
                              token: t,
                              onTransfer: () => _transfer(context, t),
                              onShareQr: () => showQrShareSheet(context, t),
                              onDelete: () => _confirmDelete(context, t),
                            ))
                        .toList(),
                  ),
                ),
      floatingActionButton: tokens.tokens.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateTokenScreen()),
              ),
              child: const Icon(Icons.add),
            ),
    );
  }

  void _transfer(BuildContext context, Token token) {
    if (!_guardTransfer(context, token)) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TransferConfirmScreen(token: token)),
    );
  }

  /// Blocks transfer of expired / used tokens with an explanatory dialog.
  bool _guardTransfer(BuildContext context, Token token) {
    if (token.isExpired) {
      _info(context, 'Token expired',
          'This token expired and can no longer be transferred.');
      return false;
    }
    if (token.isOneTimeUse && token.isUsed) {
      _info(context, 'Token used',
          'This token has already been used.');
      return false;
    }
    return true;
  }

  void _info(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Token token) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete token?'),
        content: const Text('This token will be permanently removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<TokenProvider>().deleteToken(token.id);
    }
  }
}
