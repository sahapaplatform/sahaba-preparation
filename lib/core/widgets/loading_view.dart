import 'package:flutter/material.dart';

/// اللودر اللى بيتعرض فى نص الشاشة وهو بيحمّل.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}
