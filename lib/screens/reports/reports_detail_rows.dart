part of '../reports_screen.dart';

Widget _row(
  String label,
  String value, {
  bool danger = false,
  bool bold = false,
  bool positive = false,
  VoidCallback? onInfo,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
                  color: danger ? AppTheme.dangerColor : AppTheme.textLightColor,
                ),
              ),
            ),
            if (onInfo != null) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: onInfo,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.info_outline,
                    size: 14,
                    color: AppTheme.textLightColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          color: danger
              ? AppTheme.dangerColor
              : (positive ? Colors.green.shade700 : AppTheme.textColor),
        ),
      ),
    ],
  );
}
