import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../state/activate_cubit.dart';
import '../../home/presentation/home.dart';

// ===================== activation =====================

class ActivateScreen extends StatelessWidget {
  const ActivateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ActivateCubit(),
      child: const _ActivateView(),
    );
  }
}

class _ActivateView extends StatefulWidget {
  const _ActivateView();
  @override
  State<_ActivateView> createState() => _ActivateViewState();
}

class _ActivateViewState extends State<_ActivateView> {
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ActivateCubit, ActivateState>(
      listener: (context, state) {
        // التفعيل نجح: الشاشة الرئيسية مكان التفعيل.
        if (state is ActivateSucceeded) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(
              builder: (_) => HomeScreen(restaurantName: state.restaurantName)));
        }
      },
      builder: (context, state) {
        final busy = state is ActivateBusy;
        final error = state is ActivateFailed ? state.message : null;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset('assets/logo.png', height: 120),
                      const SizedBox(height: AppSpacing.s16),
                      Text(T.s('activate_title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: AppText.fs24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: AppSpacing.s24),
                      TextField(
                        controller: ctrl,
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(fontSize: AppText.fs20, letterSpacing: 2),
                        decoration: InputDecoration(
                          hintText: T.s('activate_hint'),
                          border: const OutlineInputBorder(),
                          errorText: error,
                        ),
                        onChanged: context.read<ActivateCubit>().setCode,
                        onSubmitted: (_) =>
                            context.read<ActivateCubit>().activate(ctrl.text),
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      FilledButton(
                        onPressed: (busy || !state.canSubmit)
                            ? null
                            : () =>
                                context.read<ActivateCubit>().activate(ctrl.text),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.s12),
                          child: busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                              : Text(T.s('activate_btn'),
                                  style: const TextStyle(fontSize: AppText.fs18)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
