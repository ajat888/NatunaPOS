part of '../reports_screen.dart';

Widget _row(
  String label,
  String value, {
  bool danger = false,
  bool bold = false,
  bool positive = false,
  Color? color,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
            color: danger ? AppTheme.dangerColor : AppTheme.textLightColor,
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          color: color ??
              (danger
                  ? AppTheme.dangerColor
                  : (positive ? Colors.green.shade700 : AppTheme.textColor)),
        ),
      ),
    ],
  );
}

String _formatJuta(NumberFormat fmt, int amount) {
  if (amount < 1000000) return 'Rp ${fmt.format(amount)}';
  final juta = NumberFormat('#,##0.##', 'id').format(amount / 1000000);
  return 'Rp $juta juta';
}
