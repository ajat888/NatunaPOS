part of 'main_layout.dart';

class _SyncBadge extends StatelessWidget {
  final VoidCallback onTap;
  const _SyncBadge({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: SyncStatusService.instance.rejectedCount,
      builder: (context, rejected, _) {
        return ValueListenableBuilder<SyncState>(
          valueListenable: SyncStatusService.instance.state,
          builder: (context, state, __) {
            return ValueListenableBuilder<int>(
              valueListenable: SyncStatusService.instance.pendingCount,
              builder: (context, pendingCount, ___) {
                IconData icon;
                Color color;
                String label;
                String tooltip;
                switch (state) {
                  case SyncState.syncing:
                    icon = Icons.sync;
                    color = AppTheme.primaryColor;
                    label = 'SYNC';
                    tooltip = 'Menyinkronkan...';
                    break;
                  case SyncState.pending:
                    icon = Icons.cloud_upload_outlined;
                    color = Colors.orange.shade800;
                    label = '$pendingCount';
                    tooltip = '$pendingCount perubahan menunggu. Ketuk untuk sync.';
                    break;
                  case SyncState.failed:
                    icon = Icons.cloud_off;
                    color = AppTheme.dangerColor;
                    label = 'GAGAL';
                    tooltip = 'Sinkronisasi gagal. Ketuk untuk coba lagi.';
                    break;
                  case SyncState.idle:
                    icon = Icons.cloud_done_outlined;
                    color = Colors.green.shade700;
                    label = 'OK';
                    tooltip = 'Semua data tersinkron. Ketuk untuk sync manual.';
                    break;
                }
                final hasRejected = rejected > 0;
                return Tooltip(
                  message: hasRejected
                      ? '$rejected data ditolak server. Ketuk untuk melihat.'
                      : tooltip,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: hasRejected
                        ? () => unawaited(showRejectedSyncDialog(context))
                        : onTap,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 13, color: color),
                          const SizedBox(width: 4),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                          if (hasRejected) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.dangerColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '$rejected DITOLAK',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

extension _MainLayoutDrawerExt on _MainLayoutState {
  Widget _buildDrawerItem(int drawerIndex, IconData icon, String label) {
    final tabIndex = drawerIndex == 6 ? 4 : drawerIndex;
    final isTab = drawerIndex <= 3 || drawerIndex == 6;
    final isSelected = isTab && _selectedIndex == tabIndex;
    return ListTile(
      selected: isSelected,
      selectedTileColor: AppTheme.primaryColor.withOpacity(0.08),
      leading: Icon(
        icon,
        color: isSelected ? AppTheme.primaryColor : AppTheme.textLightColor,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppTheme.primaryColor : AppTheme.textColor,
        ),
      ),
      onTap: () => _selectDestination(drawerIndex),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      width: 280,
      backgroundColor: AppTheme.surfaceColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/natuna_logo_navy.png',
                    width: 32,
                    height: 32,
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'NatunaPOS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Smart POS & Business Analytics',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textLightColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  const Text(
                    'STATUS SYNC',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textLightColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  _SyncBadge(onTap: _trySync),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildDrawerItem(0, Icons.dashboard_outlined, 'Beranda'),
                  if (!kIsWeb)
                    _buildDrawerItem(1, Icons.point_of_sale_outlined, 'Kasir'),
                  if (!kIsWeb)
                    _buildDrawerItem(
                        2, Icons.account_balance_wallet_outlined, 'Pengeluaran'),
                  _buildDrawerItem(3, Icons.receipt_long_outlined, 'Riwayat'),
                    _buildDrawerItem(4, Icons.bar_chart_outlined, 'Laporan'),
                  if (!kIsWeb)
                    _buildDrawerItem(
                        5, Icons.lock_clock_outlined, 'Closing Harian'),
                  _buildDrawerItem(6, Icons.settings_outlined, 'Pengaturan'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}