import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// شاشة فاضية: نص بس، أو أيقونة كبيرة فوق النص (زى شاشة الطلبات الفاضية).
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.text, this.icon, this.style});

  final String text;

  /// لو موجودة، بتتعرض كبيرة رمادية فوق النص.
  final IconData? icon;

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    if (icon == null) return Center(child: Text(text, style: style));
    return ListView(children: [
      const SizedBox(height: 140),
      Icon(icon, size: 56, color: kLine),
      const SizedBox(height: AppSpacing.s12),
      Center(
          child: Text(text,
              style: style ??
                  const TextStyle(fontSize: AppText.fs15, color: kMuted))),
    ]);
  }
}
