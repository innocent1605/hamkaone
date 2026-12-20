class StaffAccount {
  StaffAccount({required this.id, required this.name, required this.pin, this.active = true});

  final int id;
  String name, pin;
  bool active;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'pin': pin, 'active': active};

  factory StaffAccount.fromJson(Map<String, dynamic> j) => StaffAccount(
        id: j['id'] as int,
        name: j['name'] as String,
        pin: j['pin'] as String,
        active: j['active'] as bool,
      );
}
