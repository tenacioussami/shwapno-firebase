class AppUser {
  final String id;
  final bool isAdmin;
  final String name, email, phone;
  final Map<String, dynamic> preferences;
  const AppUser({
    required this.id,
    this.isAdmin = false,
    required this.name,
    required this.email,
    required this.phone,
    this.preferences = const {},
  });
  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'].toString(),
    isAdmin: j['is_staff'] == true || j['is_superuser'] == true,
    name: j['name'] ?? '',
    email: j['email'] ?? '',
    phone: j['phone'] ?? '',
    preferences: Map<String, dynamic>.from(j['preferences'] ?? {}),
  );
}
