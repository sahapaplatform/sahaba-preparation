import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/error_views.dart';
import '../state/hours_cubit.dart';

// ===================== hours =====================

class HoursScreen extends StatelessWidget {
  const HoursScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HoursCubit(),
      child: const _HoursView(),
    );
  }
}

class _HoursView extends StatelessWidget {
  const _HoursView();

  /// اختيار الوقت محتاج الشاشة (showTimePicker)، فبيفضل هنا والكيوبت
  /// بيستقبل القيمة النهائية بس.
  Future<void> _pickTime(
      BuildContext context, int day, bool open, String raw) async {
    final cur = raw.toString().split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.tryParse(cur[0]) ?? 10,
          minute: cur.length > 1 ? int.tryParse(cur[1]) ?? 0 : 0),
    );
    if (t == null) return;
    final v =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (!context.mounted) return;
    context.read<HoursCubit>().setTime(day, open, v);
  }

  Widget _timeChip(BuildContext context, List<Map<String, dynamic>> hours,
      int day, bool open) {
    final raw =
        (open ? hours[day]['opens_at'] : hours[day]['closes_at']).toString();
    final v = raw.length > 5 ? raw.substring(0, 5) : raw;
    return InkWell(
      borderRadius: BorderRadius.circular(AppSizes.pill),
      onTap: () => _pickTime(context, day, open, raw),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s6),
        decoration: BoxDecoration(
          color: kBrandTint,
          borderRadius: BorderRadius.circular(AppSizes.pill),
        ),
        child: Text(v,
            style: const TextStyle(
                fontSize: AppText.fs13_5, fontWeight: FontWeight.w700, color: kBrand)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = T.lang == 'ar' ? kDaysAr : kDaysEn;
    return BlocConsumer<HoursCubit, HoursState>(
      // رسالة الحفظ (نجح / فشل) تطلع مرة واحدة لكل محاولة.
      listenWhen: (prev, next) => next.messageTick != prev.messageTick,
      listener: (context, state) {
        final key = state.messageKey;
        if (key == null) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s(key))));
      },
      builder: (context, state) {
        final hours = state.hours;
        return Scaffold(
          appBar: brandedAppBar(T.s('hours')),
          body: state.loading
              ? const LoadingView()
              : state.failed
                  ? LoadFailedView(
                      onRetry: () => context.read<HoursCubit>().retry(),
                      failure: state.failure)
                  : ListView(padding: const EdgeInsets.all(AppSpacing.s12), children: [
                      Card(
                        child: Column(children: [
                          for (var d = 0; d < 7; d++) ...[
                            if (d > 0)
                              const Divider(height: 1, indent: 14, endIndent: 14),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              child: Row(children: [
                                SizedBox(
                                  width: 64,
                                  child: Text(days[d],
                                      style: TextStyle(
                                          fontSize: AppText.fs14_5,
                                          fontWeight: FontWeight.w700,
                                          color: hours[d]['is_closed'] == true
                                              ? kMuted
                                              : kInk)),
                                ),
                                if (hours[d]['is_closed'] == true)
                                  Text(T.s('closed_day'),
                                      style: const TextStyle(
                                          fontSize: AppText.fs13_5,
                                          color: kMuted,
                                          fontStyle: FontStyle.italic))
                                else ...[
                                  _timeChip(context, hours, d, true),
                                  const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 6),
                                    child: Text('—',
                                        style: TextStyle(color: kMuted)),
                                  ),
                                  _timeChip(context, hours, d, false),
                                ],
                                const Spacer(),
                                Switch(
                                    value: hours[d]['is_closed'] != true,
                                    onChanged: (v) => context
                                        .read<HoursCubit>()
                                        .setOpen(d, v)),
                              ]),
                            ),
                          ],
                        ]),
                      ),
                      const SizedBox(height: AppSpacing.s14),
                      FilledButton(
                          onPressed: state.saving
                              ? null
                              : () => context.read<HoursCubit>().save(),
                          child: Text(T.s('save'))),
                    ]),
        );
      },
    );
  }
}
