import 'package:material_ui/material_ui.dart';

import '../constants/i18n.dart';

/// زرار «حاول تاني» اللى بيتعرض لو التحميل فشل.
class RetryButton extends StatelessWidget {
  const RetryButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
      child: TextButton(onPressed: onPressed, child: Text(T.s('retry'))));
}
