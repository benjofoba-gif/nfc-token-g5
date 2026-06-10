import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../database/database_helper.dart';
import '../../models/access_log_model.dart';

/// Module 3 — Historique et Audit.
///
/// Consultation des passages enregistrés localement, avec tri par date
/// et possibilité de purger la base de données de test.
class AuditHistoryScreen extends StatefulWidget {
  const AuditHistoryScreen({super.key});

  @override
  State<AuditHistoryScreen> createState() => _AuditHistoryScreenState();
}

class _AuditHistoryScreenState extends State<AuditHistoryScreen> {
  List<AccessLog> _logs = [];
  bool _sortAscending = false; // newest first by default
  AccessStatus? _filterStatus;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final db = DatabaseHelper.instance;
    List<AccessLog> logs;
    if (_filterStatus != null) {
      logs = await db.getAccessLogsByStatus(_filterStatus!);
    } else {
      logs = _sortAscending
          ? await db.getAccessLogsAscending()
          : await db.getAllAccessLogs();
    }
    if (mounted) setState(() => _logs = logs);
  }

  Future<void> _purgeLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Purger l\'historique ?'),
        content: const Text(
            'Cette action supprimera tous les logs d\'accès. Cette opération est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Purger', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteAllAccessLogs();
      _loadLogs();
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year} '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}:'
        '${dt.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique & Audit'),
        actions: [
          IconButton(
            icon: Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
            tooltip: _sortAscending ? 'Plus ancien d\'abord' : 'Plus récent d\'abord',
            onPressed: () {
              setState(() => _sortAscending = !_sortAscending);
              _loadLogs();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Purger l\'historique',
            onPressed: _purgeLogs,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Filter chips ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.md, vertical: AppDimens.sm),
            child: Row(
              children: [
                const Text('Filtrer : ', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: AppDimens.sm),
                FilterChip(
                  label: const Text('Tous'),
                  selected: _filterStatus == null,
                  onSelected: (_) {
                    setState(() => _filterStatus = null);
                    _loadLogs();
                  },
                ),
                const SizedBox(width: AppDimens.sm),
                FilterChip(
                  label: const Text('Autorisé'),
                  selected: _filterStatus == AccessStatus.granted,
                  onSelected: (_) {
                    setState(() => _filterStatus = AccessStatus.granted);
                    _loadLogs();
                  },
                ),
                const SizedBox(width: AppDimens.sm),
                FilterChip(
                  label: const Text('Refusé'),
                  selected: _filterStatus == AccessStatus.denied,
                  onSelected: (_) {
                    setState(() => _filterStatus = AccessStatus.denied);
                    _loadLogs();
                  },
                ),
              ],
            ),
          ),

          // ── Stats summary ───────────────────────────────────────────────
          if (_logs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimens.md),
              child: Row(
                children: [
                  _statChip('${_logs.where((l) => l.status == AccessStatus.granted).length} autorisés',
                      AppColors.success),
                  const SizedBox(width: AppDimens.sm),
                  _statChip('${_logs.where((l) => l.status == AccessStatus.denied).length} refusés',
                      AppColors.error),
                ],
              ),
            ),
          const Divider(),

          // ── Log list ────────────────────────────────────────────────────
          Expanded(
            child: _logs.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 64, color: AppColors.textSecondary),
                        SizedBox(height: AppDimens.md),
                        Text('Aucun passage enregistré',
                            style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _logs.length,
                    itemBuilder: (_, i) {
                      final log = _logs[i];
                      final isGranted = log.status == AccessStatus.granted;
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: AppDimens.md, vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: (isGranted
                                    ? AppColors.success
                                    : AppColors.error)
                                .withValues(alpha: 0.15),
                            child: Icon(
                              isGranted ? Icons.check : Icons.close,
                              color: isGranted
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                          ),
                          title: Text(
                            '${log.badgeName} (${log.badgeId})',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${isGranted ? 'Accès Autorisé' : 'Accès Refusé'}'
                            '${log.denialReason != null ? ' — ${log.denialReason}' : ''}'
                            '\n${_formatDate(log.timestamp)}',
                          ),
                          isThreeLine: true,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (isGranted
                                      ? AppColors.success
                                      : AppColors.error)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isGranted ? 'OK' : 'KO',
                              style: TextStyle(
                                color: isGranted
                                    ? AppColors.success
                                    : AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w600, fontSize: 13)),
    );
  }
}
