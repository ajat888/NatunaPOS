part of '../closing_screen.dart';

class _ClosingCashSection extends StatelessWidget {
  final bool cashChecked;
  final ValueChanged<bool> onCheckedChanged;
  final bool logoutAfter;
  final ValueChanged<bool> onLogoutChanged;
  final VoidCallback? onSubmit;
  final bool isSaving;

  const _ClosingCashSection({
    required this.cashChecked,
    required this.onCheckedChanged,
    required this.logoutAfter,
    required this.onLogoutChanged,
    required this.onSubmit,
    required this.isSaving,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'CEK LACI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppTheme.textLightColor,
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: cashChecked,
            onChanged:
                isSaving ? null : (v) => onCheckedChanged(v ?? false),
            title: const Text(
              'Laci sudah saya hitung dan cocok dengan Cash Seharusnya',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.textColor,
              ),
            ),
            activeColor: AppTheme.primaryColor,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: logoutAfter,
            onChanged:
                isSaving ? null : (v) => onLogoutChanged(v ?? false),
            title: const Text(
              'Logout setelah closing',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.textColor,
              ),
            ),
            subtitle: const Text(
              'Hari kerja selesai — user akan keluar dari aplikasi.',
              style: TextStyle(fontSize: 11),
            ),
            activeColor: AppTheme.primaryColor,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: isSaving ? null : onSubmit,
            icon: const Icon(Icons.lock_outline),
            label: Text(isSaving ? 'MENYIMPAN...' : 'TUTUP BUKU'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ],
      ),
    );
  }
}
