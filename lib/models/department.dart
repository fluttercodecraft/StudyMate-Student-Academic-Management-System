import 'package:study_mate/models/semester.dart';

/// Represents an academic department containing its own semesters & subjects.
class Department {
  final String id;
  final String name;
  final String? description;
  final List<String> specializations;
  final List<Semester> semesters;
  final bool isCurriculumAvailable;

  const Department({
    required this.id,
    required this.name,
    this.description,
    this.specializations = const [],
    this.semesters = const [],
    this.isCurriculumAvailable = true,
  });

  Department copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? specializations,
    List<Semester>? semesters,
    bool? isCurriculumAvailable,
  }) {
    return Department(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      specializations: specializations ?? this.specializations,
      semesters: semesters ?? this.semesters,
      isCurriculumAvailable:
          isCurriculumAvailable ?? this.isCurriculumAvailable,
    );
  }
}

