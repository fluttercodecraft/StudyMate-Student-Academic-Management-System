import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/features/teacher/widgets/teacher_course_picker.dart';
import 'package:study_mate/services/notification_service.dart';

class AddNoteScreen extends StatefulWidget {
  const AddNoteScreen({super.key});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _contentCtrl = TextEditingController();

  List<Map<String, String>> _courses = [];
  String? _courseId;
  String? _dept;
  int? _sem;
  String? _section;

  Uint8List? _fileBytes;
  String? _fileName;

  bool _loadingCourses = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    try {
      final list = await loadTeacherCourses();
      if (!mounted) return;
      setState(() {
        _courses = list;
        _loadingCourses = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingCourses = false);
      UiHelper.showSnackBar(context, 'Could not load courses: $e');
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result == null) return;

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        if (mounted) {
          UiHelper.showSnackBar(context, 'Could not read that file.');
        }
        return;
      }

      if (bytes.length > AppConstants.maxPdfSizeBytes) {
        if (mounted) {
          UiHelper.showSnackBar(
            context,
            'PDF is ${FileHelper.formatSize(bytes.length)}. The limit is 3 MB.',
          );
        }
        return;
      }

      if (!mounted) return;
      setState(() {
        _fileBytes = bytes;
        _fileName = file.name;
      });
    } catch (e) {
      if (mounted) UiHelper.showSnackBar(context, 'Could not pick the file: $e');
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    final dept = _dept;
    final sem = _sem;
    final section = _section;

    if (_courseId == null) {
      return UiHelper.showSnackBar(context, 'Please select a course.');
    }
    if (dept == null || sem == null || section == null) {
      return UiHelper.showSnackBar(
        context,
        'Please choose department, semester and section.',
      );
    }
    if (title.isEmpty) {
      return UiHelper.showSnackBar(context, 'Please enter a title.');
    }
    if (content.isEmpty && _fileBytes == null) {
      return UiHelper.showSnackBar(
        context,
        'Write some notes or attach a PDF.',
      );
    }

    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) {
      return UiHelper.showSnackBar(context, 'Please log in again.');
    }

    setState(() => _saving = true);

    try {
      final course = _courses.firstWhere((c) => c['id'] == _courseId);
      final nameSnapshot = await SupabaseDatabase.instance
          .ref('users/${user.uid}/name')
          .get();
      final teacherName =
          nameSnapshot.value?.toString().trim().isNotEmpty == true
              ? nameSnapshot.value.toString()
              : (user.displayName ?? 'Teacher');

      final id = SupabaseDatabase.instance.ref('notes').push().key;
      if (id == null) throw Exception('Could not generate a note ID.');

      final hasFile = _fileBytes != null;
      final updates = <String, Object?>{
        'notes/$id': {
          'noteId': id,
          'title': title,
          'content': content,
          'courseId': _courseId,
          'courseName': course['name'],
          'department': dept,
          'semester': sem,
          'section': section,
          'teacherId': user.uid,
          'teacherName': teacherName,
          'createdAt': ServerValue.timestamp,
          'hasFile': hasFile,
          if (hasFile) 'fileName': _fileName,
          if (hasFile) 'fileSize': _fileBytes!.length,
        },
        if (hasFile)
          'noteFiles/$id': {
            'fileName': _fileName,
            'size': _fileBytes!.length,
            'data': base64Encode(_fileBytes!),
          },
      };

      await SupabaseDatabase.instance.ref().update(updates);
      NotificationService.broadcastToAudience(
        department: dept,
        semester: sem.toString(),
        section: section,
        title: 'New Study Notes: $title',
        message: 'New notes published for ${course['name']}.',
        type: 'note',
        relatedId: id,
      );

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Notes posted successfully.',
        isSuccess: true,
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) UiHelper.showSnackBar(context, 'Could not save notes: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'New Notes',
            gradientColors: AppGradientHeader.teacherGradient,
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FormFieldLabel(text: 'Who is this for?'),
                      AcademicPicker(
                        accent: AppColors.secondary,
                        department: _dept,
                        semester: _sem,
                        section: _section,
                        onDepartment: (v) => setState(() => _dept = v),
                        onSemester: (v) => setState(() => _sem = v),
                        onSection: (v) => setState(() => _section = v),
                      ),
                      const SizedBox(height: 18),
                      const FormFieldLabel(text: 'Course'),
                      TeacherCourseField(
                        loading: _loadingCourses,
                        courses: _courses,
                        selectedCourseId: _courseId,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _courseId = value),
                      ),
                      const SizedBox(height: 18),
                      const FormFieldLabel(text: 'Title'),
                      AppTextField(
                        controller: _titleCtrl,
                        hint: 'e.g. Chapter 3: Linked Lists',
                        textCapitalization: TextCapitalization.sentences,
                        focusColor: AppColors.secondary,
                        isDense: true,
                      ),
                      const SizedBox(height: 18),
                      const FormFieldLabel(text: 'Notes'),
                      AppTextField(
                        controller: _contentCtrl,
                        maxLines: 8,
                        minLines: 5,
                        hint:
                            'Write the lesson notes here (optional if you attach a PDF)',
                        textCapitalization: TextCapitalization.sentences,
                        focusColor: AppColors.secondary,
                        isDense: true,
                      ),
                      const SizedBox(height: 18),
                      const FormFieldLabel(text: 'Attachment (PDF, optional)'),
                      _attachField(),
                      const SizedBox(height: 28),
                      AppButton(
                        label: 'Post Notes',
                        backgroundColor: AppColors.secondary,
                        isLoading: _saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attachField() {
    if (_fileBytes == null) {
      return InkWell(
        onTap: _pickPdf,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.secondary.withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.attach_file_rounded,
                color: AppColors.secondary,
                size: 21,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Attach a PDF (max 3 MB)',
                  style: TextStyle(fontSize: 14, color: AppColors.secondary),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.picture_as_pdf_rounded,
            color: AppColors.errorDark,
            backgroundColor: AppColors.errorLight,
            size: 42,
            radius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _fileName ?? 'document.pdf',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  FileHelper.formatSize(_fileBytes!.length),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove PDF',
            onPressed: _saving
                ? null
                : () => setState(() {
                      _fileBytes = null;
                      _fileName = null;
                    }),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
