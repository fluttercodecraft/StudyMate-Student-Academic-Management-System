import 'package:flutter/foundation.dart';
import 'package:study_mate/models/department.dart';
import 'package:study_mate/models/semester.dart';
import 'package:study_mate/models/subject.dart';

/// Holds and manages the academic hierarchy: Department -> Semester -> Subjects.
///
/// NOTE: Initialized with the 7 UET Mardan department names only.
/// Semesters and subjects are intentionally left unpopulated until the official
/// UET Mardan Undergraduate Prospectus 2023-24 PDF is supplied in the workspace.
class DepartmentData extends ChangeNotifier {
  DepartmentData._();
  static final DepartmentData instance = DepartmentData._();

  final List<Department> _departments = [
    const Department(
      id: 'dept_cse_swe',
      name: 'Computer Software Engineering',
      description:
          'Prospectus curriculum not yet imported. Add manually or import after supplying the PDF.',
      isCurriculumAvailable: false,
    ),
    const Department(
      id: 'dept_ee',
      name: 'Electrical Engineering',
      description:
          'Supports Power Engineering and Communications Engineering streams once imported.',
      specializations: [
        'Power Engineering',
        'Communications Engineering',
      ],
      isCurriculumAvailable: false,
    ),
    const Department(
      id: 'dept_telecom',
      name: 'Telecommunication Engineering',
      description:
          'Prospectus curriculum not yet imported. Missing early semesters remain marked unavailable.',
      isCurriculumAvailable: false,
    ),
    const Department(
      id: 'dept_cs',
      name: 'Computer Science',
      description:
          'Maintains General Computer Science, Artificial Intelligence, and Data Science options separately.',
      specializations: [
        'General Computer Science',
        'Artificial Intelligence Specialization',
        'Data Science Specialization',
      ],
      isCurriculumAvailable: false,
    ),
    const Department(
      id: 'dept_civil',
      name: 'Civil Engineering',
      description: 'Prospectus curriculum not yet imported.',
      isCurriculumAvailable: false,
    ),
    const Department(
      id: 'dept_nsh',
      name: 'Natural Sciences and Humanities',
      description:
          'Includes BS English and related programs once imported from prospectus.',
      isCurriculumAvailable: false,
    ),
    const Department(
      id: 'dept_mech',
      name: 'Mechanical Engineering',
      description: 'Prospectus curriculum not yet imported.',
      isCurriculumAvailable: false,
    ),
  ];

  // ---------------------------------------------------------------------------
  // Read helpers
  // ---------------------------------------------------------------------------

  List<Department> getDepartments() => List.unmodifiable(_departments);

  List<String> getDepartmentNames() =>
      _departments.map((d) => d.name).toList(growable: false);

  Department? getDepartmentById(String departmentId) {
    for (final d in _departments) {
      if (d.id == departmentId) return d;
    }
    return null;
  }

  List<Semester> getSemesters(
    String departmentId, {
    String? specialization,
  }) {
    final dept = getDepartmentById(departmentId);
    if (dept == null) return const [];

    final filtered = specialization == null || specialization.isEmpty
        ? dept.semesters
        : dept.semesters
            .where((s) => s.specialization == specialization)
            .toList();

    final sorted = List<Semester>.from(filtered)
      ..sort((a, b) => a.number.compareTo(b.number));
    return List.unmodifiable(sorted);
  }

  List<Subject> getSubjects(String departmentId, String semesterId) {
    final dept = getDepartmentById(departmentId);
    if (dept == null) return const [];
    for (final sem in dept.semesters) {
      if (sem.id == semesterId) return List.unmodifiable(sem.subjects);
    }
    return const [];
  }

  // ---------------------------------------------------------------------------
  // Create helpers
  // ---------------------------------------------------------------------------

  void addDepartment(Department department) {
    final normalized = department.name.trim().toLowerCase();
    final duplicate =
        _departments.any((d) => d.name.trim().toLowerCase() == normalized);
    if (duplicate) {
      throw ArgumentError('A department named "${department.name}" already exists.');
    }
    _departments.add(department);
    notifyListeners();
  }

  void addSemester(String departmentId, Semester semester) {
    final deptIndex = _departments.indexWhere((d) => d.id == departmentId);
    if (deptIndex == -1) {
      throw ArgumentError('Department not found.');
    }

    final dept = _departments[deptIndex];
    final duplicate = dept.semesters.any(
      (s) =>
          s.number == semester.number &&
          (s.specialization ?? '') == (semester.specialization ?? ''),
    );
    if (duplicate) {
      throw ArgumentError(
        'Semester ${semester.number} already exists in ${dept.name}.',
      );
    }

    final updatedSemesters = [...dept.semesters, semester]
      ..sort((a, b) => a.number.compareTo(b.number));
    _departments[deptIndex] = dept.copyWith(semesters: updatedSemesters);
    notifyListeners();
  }

  void addSubject(String departmentId, String semesterId, Subject subject) {
    final deptIndex = _departments.indexWhere((d) => d.id == departmentId);
    if (deptIndex == -1) {
      throw ArgumentError('Department not found.');
    }

    final dept = _departments[deptIndex];
    final semIndex = dept.semesters.indexWhere((s) => s.id == semesterId);
    if (semIndex == -1) {
      throw ArgumentError('Semester not found.');
    }

    final sem = dept.semesters[semIndex];
    final normalizedName = subject.name.trim().toLowerCase();
    final duplicate = sem.subjects.any(
      (existing) => existing.name.trim().toLowerCase() == normalizedName,
    );
    if (duplicate) {
      throw ArgumentError(
        '"${subject.name}" already exists in ${sem.title}.',
      );
    }

    final updatedSubjects = [...sem.subjects, subject];
    final updatedSemesters = List<Semester>.from(dept.semesters);
    updatedSemesters[semIndex] = sem.copyWith(subjects: updatedSubjects);
    _departments[deptIndex] = dept.copyWith(semesters: updatedSemesters);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Update helpers
  // ---------------------------------------------------------------------------

  void updateDepartment(String departmentId, Department updated) {
    final index = _departments.indexWhere((d) => d.id == departmentId);
    if (index == -1) {
      throw ArgumentError('Department not found.');
    }

    final normalized = updated.name.trim().toLowerCase();
    final duplicate = _departments.any(
      (d) => d.id != departmentId && d.name.trim().toLowerCase() == normalized,
    );
    if (duplicate) {
      throw ArgumentError('A department named "${updated.name}" already exists.');
    }

    _departments[index] = updated;
    notifyListeners();
  }

  void updateSemester(String semesterId, Semester updated) {
    for (var dIdx = 0; dIdx < _departments.length; dIdx++) {
      final dept = _departments[dIdx];
      final sIdx = dept.semesters.indexWhere((s) => s.id == semesterId);
      if (sIdx == -1) continue;

      final duplicate = dept.semesters.any(
        (s) =>
            s.id != semesterId &&
            s.number == updated.number &&
            (s.specialization ?? '') == (updated.specialization ?? ''),
      );
      if (duplicate) {
        throw ArgumentError(
          'Semester ${updated.number} already exists in ${dept.name}.',
        );
      }

      final updatedSemesters = List<Semester>.from(dept.semesters);
      updatedSemesters[sIdx] = updated;
      updatedSemesters.sort((a, b) => a.number.compareTo(b.number));
      _departments[dIdx] = dept.copyWith(semesters: updatedSemesters);
      notifyListeners();
      return;
    }
    throw ArgumentError('Semester not found.');
  }

  void updateSubject(String subjectId, Subject updated) {
    for (var dIdx = 0; dIdx < _departments.length; dIdx++) {
      final dept = _departments[dIdx];
      for (var sIdx = 0; sIdx < dept.semesters.length; sIdx++) {
        final sem = dept.semesters[sIdx];
        final subIdx = sem.subjects.indexWhere((sub) => sub.id == subjectId);
        if (subIdx == -1) continue;

        final normalized = updated.name.trim().toLowerCase();
        final duplicate = sem.subjects.any(
          (sub) =>
              sub.id != subjectId &&
              sub.name.trim().toLowerCase() == normalized,
        );
        if (duplicate) {
          throw ArgumentError(
            '"${updated.name}" already exists in ${sem.title}.',
          );
        }

        final updatedSubjects = List<Subject>.from(sem.subjects);
        updatedSubjects[subIdx] = updated;
        final updatedSemesters = List<Semester>.from(dept.semesters);
        updatedSemesters[sIdx] = sem.copyWith(subjects: updatedSubjects);
        _departments[dIdx] = dept.copyWith(semesters: updatedSemesters);
        notifyListeners();
        return;
      }
    }
    throw ArgumentError('Subject not found.');
  }

  // ---------------------------------------------------------------------------
  // Delete helpers
  // ---------------------------------------------------------------------------

  void deleteDepartment(String departmentId) {
    _departments.removeWhere((d) => d.id == departmentId);
    notifyListeners();
  }

  void deleteSemester(String semesterId) {
    for (var dIdx = 0; dIdx < _departments.length; dIdx++) {
      final dept = _departments[dIdx];
      final before = dept.semesters.length;
      final remaining =
          dept.semesters.where((s) => s.id != semesterId).toList();
      if (remaining.length != before) {
        _departments[dIdx] = dept.copyWith(semesters: remaining);
        notifyListeners();
        return;
      }
    }
  }

  void deleteSubject(String subjectId) {
    for (var dIdx = 0; dIdx < _departments.length; dIdx++) {
      final dept = _departments[dIdx];
      for (var sIdx = 0; sIdx < dept.semesters.length; sIdx++) {
        final sem = dept.semesters[sIdx];
        final before = sem.subjects.length;
        final remaining =
            sem.subjects.where((sub) => sub.id != subjectId).toList();
        if (remaining.length != before) {
          final updatedSemesters = List<Semester>.from(dept.semesters);
          updatedSemesters[sIdx] = sem.copyWith(subjects: remaining);
          _departments[dIdx] = dept.copyWith(semesters: updatedSemesters);
          notifyListeners();
          return;
        }
      }
    }
  }
}

