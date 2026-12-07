import 'package:flutter/material.dart';

// Web has no push/alarm/battery tiles: orders poll instead.
List<Widget> nativeSettingsTiles(BuildContext context, void Function() refresh) =>
    const [];
