/// Category of a curriculum subject.
enum SubjectType {
  theory('Theory'),
  lab('Lab'),
  elective('Elective');

  final String label;
  const SubjectType(this.label);
}

/// Represents a single academic subject belonging to a semester.
class Subject {
  final String id;
  final String name;
  final String? code;
  final String? creditHours;
  final SubjectType type;

  const Subject({
    required this.id,
    required this.name,
    this.code,
    this.creditHours,
    this.type = SubjectType.theory,
  });

  Subject copyWith({
    String? id,
    String? name,
    String? code,
    String? creditHours,
    SubjectType? type,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      creditHours: creditHours ?? this.creditHours,
      type: type ?? this.type,
    );
  }
}

