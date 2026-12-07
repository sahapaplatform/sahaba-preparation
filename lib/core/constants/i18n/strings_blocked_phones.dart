// نصوص الأرقام المحظورة — عربى وإنجليزى جنب بعض، والمفاتيح زى ما هى عشان T.s ميتغيرش.

const Map<String, String> kArBlockedPhones = {
  'block_phone': 'حظر الرقم',
  'unblock_phone': 'فك الحظر',
  'block_confirm': 'الرقم ده مش هيقدر يطلب من متجرك تاني. تقدر تفك الحظر في أي وقت.',
  'blocked_done': 'الرقم اتحظر',
  'unblocked_done': 'الحظر اتفك',
  'blocked_list': 'الأرقام المحظورة',
  'blocked_empty': 'مفيش أرقام محظورة',
  'blocked_load_failed': 'مقدرناش نجيب الأرقام المحظورة',
  'block_state_unknown': 'مش عارفين حالة الرقم دلوقتي',
};

const Map<String, String> kEnBlockedPhones = {
  'block_phone': 'Block number',
  'unblock_phone': 'Unblock',
  'block_confirm': 'This number will no longer be able to order from your store. You can unblock it anytime.',
  'blocked_done': 'Number blocked',
  'unblocked_done': 'Number unblocked',
  'blocked_list': 'Blocked numbers',
  'blocked_empty': 'No blocked numbers',
  'blocked_load_failed': "Couldn't load blocked numbers",
  'block_state_unknown': "Can't tell if this number is blocked",
};
