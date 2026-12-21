/// Public account data. Passwords never belong in this model.
class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.academicId,
    required this.email,
  });

  final String id;
  final String fullName;
  final String academicId;
  final String email;
}
