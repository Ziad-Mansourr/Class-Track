class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String studentID;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.studentID = '',
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? '',
      studentID: map['studentID'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    final map = {'name': name, 'email': email, 'role': role};
    if (role == 'student') map['studentID'] = studentID;
    return map;
  }
}
