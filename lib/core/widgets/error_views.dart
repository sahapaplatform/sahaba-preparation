import 'package:material_ui/material_ui.dart';

import '../constants/i18n.dart';
import '../network/api_error.dart';
import '../theme/theme.dart';

// ===================== error views =====================
// مكان واحد لشكل الفشل: رسالة عربية بسيطة للموظف، وسطر تشخيص صغير باهت تحتها
// بالتفاصيل التقنية. «مفيش نت» ≠ «السيرفر بيرجع خطأ»، والشاشة لازم تفرّق.

/// سطر التشخيص: «500 · INTERNAL». بيتعرض صغير وباهت تحت الرسالة الأساسية.
class ErrorDetailLine extends StatelessWidget {
  const ErrorDetailLine({super.key, required this.failure});

  final ApiFailure? failure;

  @override
  Widget build(BuildContext context) {
    final d = failure?.detail;
    if (d == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(d,
          textAlign: TextAlign.center,
          // السطر تقني (500 · INTERNAL): اتجاهه LTR عشان الترتيب يبان صح جوه واجهة عربية.
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontSize: AppText.fs11, color: kMuted)),
    );
  }
}

/// شريط فوق الشاشة لما التحديث التلقائي يفشل والبيانات القديمة لسه معروضة.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.failure});

  final ApiFailure failure;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: kAmberSoft,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        child: Column(children: [
          Text(
              failure.offline
                  ? T.s('offline_banner')
                  : T.s('server_error_banner'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: AppText.fs12_5, color: kAmberInk)),
          ErrorDetailLine(failure: failure),
        ]),
      );
}

/// شاشة فشل التحميل: الرسالة + سطر التشخيص + «حاول تاني».
class LoadFailedView extends StatelessWidget {
  const LoadFailedView(
      {super.key, required this.onRetry, this.failure, this.message});

  final VoidCallback onRetry;
  final ApiFailure? failure;

  /// الرسالة الخاصة بالشاشة (زي «مقدرناش نجيب الأرقام المحظورة»). بتتستخدم
  /// للفشل الشبكي بس؛ فشل السيرفر ليه رسالته الواضحة.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final server = f != null && !f.offline;
    final msg = server ? T.s('server_error') : (message ?? T.s('load_failed'));
    return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(msg, textAlign: TextAlign.center),
      ErrorDetailLine(failure: f),
      TextButton(onPressed: onRetry, child: Text(T.s('retry'))),
    ]));
  }
}
