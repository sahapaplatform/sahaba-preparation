// نصوص شاشة التحديث.
const kUpdAvailable = 'تحديث جديد متاح';
const kUpdRequired = 'لازم تحدّث التطبيق عشان يكمل شغل.';
const kUpdOptional = 'فيه نسخة أحدث من التطبيق.';
const kUpdLater = 'لاحقاً';
const kUpdNow = 'تحديث الآن';
const kUpdUpToDate = 'التطبيق محدث لآخر نسخة ✓';
const kUpdCheckFailed = 'معرفناش نتحقق من التحديث. تأكد من النت وحاول تاني.';
const kUpdTitle = 'تحديث التطبيق';
const kUpdOk = 'تمام';
String updNotes(String notes) => notes.isEmpty ? '' : '\n$notes';
