/// Public profile fields returned by Laravel. Never holds a password.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.photoPath,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String? photoUrl;
  final String? photoPath;
  final DateTime? createdAt;

  factory User.fromJson(Map<String, dynamic> data) => User(
    id: data['id'].toString(),
    name: data['name'] as String,
    email: data['email'] as String,
    photoUrl: data['profile_photo_url'] as String?,
    photoPath: data['profile_photo_path'] as String?,
    createdAt: DateTime.tryParse(data['created_at']?.toString() ?? ''),
  );
}
