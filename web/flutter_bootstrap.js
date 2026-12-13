{{flutter_js}}
{{flutter_build_config}}

// CanvasKit من CDN جوجل بدل نسخة /canvaskit/ المحلية.
// نفس الملف بالظبط لنفس engineRevision — الـloader بيتحقق من الـwasm hash اللي في
// buildConfig، فالملف اللي جاي من gstatic هو نفسه اللي كنا بنقدمه.
// السبب: ~1.5 ميجا من كل تحميل بارد كانت بتتحمّل من Firebase Hosting، والباندويدث
// وصل 87% من الحد الشهري.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: `https://www.gstatic.com/flutter-canvaskit/${_flutter.buildConfig.engineRevision}/`,
  },
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
});
