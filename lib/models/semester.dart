import 'package:study_mate/models/subject.dart';

/// Represents a semester inside a department (with optional specialization track).
class Semester {
  final String id;
  final int number;
  final String? specialization;
  final List<Subject> subjects;

  const Semester({
    required this.id,
    required this.number,
    this.specialization,
    this.subjects = const [],
  });

  String get title => 'Semester $number';

  Semester copyWith({
    String? id,
    int? number,
    String? specialization,
    List<Subject>? subjects,
  }) {
    return Semester(
      id: id ?? this.id,
      number: number ?? this.number,
      specialization: specialization ?? this.specialization,
      subjects: subjects ?? this.subjects,
    );
  }
}

