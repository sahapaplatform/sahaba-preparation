import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

// Shared branded app bar: سحابة logo next to the screen title.
PreferredSizeWidget brandedAppBar(String title, {PreferredSizeWidget? bottom}) {
  return AppBar(
    title: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/logo.png', height: 30),
        const SizedBox(width: AppSpacing.s10),
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
      ],
    ),
    bottom: bottom,
  );
}
