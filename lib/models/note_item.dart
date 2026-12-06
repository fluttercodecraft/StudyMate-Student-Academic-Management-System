import 'dart:typed_data';

/// Represents study notes posted for a specific department, semester, and section.
class NoteItemModel {
  final String id;
  final String title;
  final String content;
  final String courseId;
  final String courseName;
  final String department;
  final int semester;
  final String section;
  final String teacherId;
  final String teacherName;
  final DateTime createdAt;
  final String? fileName;
  final Uint8List? fileBytes;
  final int? fileSize;

  const NoteItemModel({
    required this.id,
    required this.title,
    required this.content,
    required this.courseId,
    required this.courseName,
    required this.department,
    required this.semester,
    required this.section,
    required this.teacherId,
    required this.teacherName,
    required this.createdAt,
    this.fileName,
    this.fileBytes,
    this.fileSize,
  });

  bool get hasFile => fileName != null && fileName!.isNotEmpty;
}

