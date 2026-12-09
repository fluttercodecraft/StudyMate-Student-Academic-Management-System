import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/Services/course_service.dart';

class AddCourseScreen extends StatefulWidget {
  const AddCourseScreen({super.key});

  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _courseNameController = TextEditingController();
  final _courseCodeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final CourseService _courseService = CourseService();

  bool _isLoading = false;

  @override
  void dispose() {
    _courseNameController.dispose();
    _courseCodeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _addCourse() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    final user = AppDataStore.instance.currentUser;
    if (user == null) {
      UiHelper.showSnackBar(context, 'Please log in again.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _courseService.addCourse(
        courseName: _courseNameController.text.trim(),
        courseCode: _courseCodeController.text.trim(),
        description: _descriptionController.text.trim(),
        teacherId: user.id,
        teacherName: user.name.isNotEmpty ? user.name : 'Teacher',
        department: user.department,
        semester: user.semester,
      );

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Course added successfully!',
        isSuccess: true,
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not add course: $error',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Add Course',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.surface,
                      size: 32,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Create New Course',
                      style: TextStyle(
                        color: AppColors.surface,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add course information for your students.',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Course Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 15),
              const FormFieldLabel(
                text: 'Course Name',
                color: AppColors.textLabel,
              ),
              AppTextField(
                controller: _courseNameController,
                hint: 'e.g. Data Structures & Algorithms',
                prefixIcon: Icons.book_rounded,
                textInputAction: TextInputAction.next,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter course name'
                    : null,
              ),
              const SizedBox(height: 18),
              const FormFieldLabel(
                text: 'Course Code',
                color: AppColors.textLabel,
              ),
              AppTextField(
                controller: _courseCodeController,
                hint: 'e.g. CSE-301',
                prefixIcon: Icons.tag_rounded,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.characters,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter course code'
                    : null,
              ),
              const SizedBox(height: 18),
              const FormFieldLabel(
                text: 'Description',
                color: AppColors.textLabel,
              ),
              AppTextField(
                controller: _descriptionController,
                hint: 'Enter a short course description...',
                prefixIcon: Icons.description_rounded,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter course description'
                    : null,
              ),
              const SizedBox(height: 30),
              AppButton(
                label: 'Add Course',
                icon: Icons.add_circle_outline_rounded,
                height: 54,
                borderRadius: 14,
                isLoading: _isLoading,
                onPressed: _addCourse,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
