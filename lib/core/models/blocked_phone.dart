/// رقم محظور من الطلب عند متجر واحد (شكل الرد من `app/blocked-phones`).
class BlockedPhone {
  final String id;
  final String phone;
  const BlockedPhone({required this.id, required this.phone});

  factory BlockedPhone.fromJson(Map<String, dynamic> j) =>
      BlockedPhone(id: '${j['id']}', phone: '${j['phone']}');

  Map<String, dynamic> toJson() => {'id': id, 'phone': phone};
}
