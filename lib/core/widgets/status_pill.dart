import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_sizes.dart';

// One place for the small colored pill used for statuses.
Widget statusPill(String label, Color color, {double fontSize = 12}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10, vertical: AppSpacing.s4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppSizes.pill),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: fontSize, fontWeight: FontWeight.w700, color: color)),
    );
