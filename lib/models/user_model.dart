import 'dart:typed_data';
import 'package:study_mate/core/constants/app_constants.dart';

/// Represents a Student, Teacher, or Administrator user in local session state.
class UserModel {
  final String id;
  final String name;
  final String email;
  final String password;
  final String role;
  final String? department;
  final int? semester;
  final String? section;
  final String? subject;
  final Uint8List? photoBytes;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.password = '123456',
    required this.role,
    this.department,
    this.semester,
    this.section,
    this.subject,
    this.photoBytes,
  });

  bool get isStudent => role.toLowerCase() == AppConstants.roleStudent;
  bool get isTeacher => role.toLowerCase() == AppConstants.roleTeacher;
  bool get isAdmin {
    final lower = role.toLowerCase();
    return lower == AppConstants.roleAdmin || lower == 'admin';
  }

  Map<String, dynamic> toAcademicMap() {
    return {
      'department': department ?? '',
      'semester': semester?.toString() ?? '',
      'section': section ?? '',
    };
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? password,
    String? role,
    String? department,
    int? semester,
    String? section,
    String? subject,
    Uint8List? photoBytes,
    bool clearPhoto = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      role: role ?? this.role,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      section: section ?? this.section,
      subject: subject ?? this.subject,
      photoBytes: clearPhoto ? null : (photoBytes ?? this.photoBytes),
    );
  }
}

