import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/core/services/study_mate_auth_service.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/models/user_model.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  bool _isUploading = false;

  Future<void> _changeProfilePicture() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 800,
      );
      if (image == null) return;
      final Uint8List bytes = await image.readAsBytes();
      setState(() => _isUploading = true);
      AppDataStore.instance.updateCurrentUser(photoBytes: bytes);
      if (mounted) {
        setState(() => _isUploading = false);
        UiHelper.showSnackBar(
          context,
          'Profile picture updated successfully!',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        UiHelper.showSnackBar(
          context,
          'Failed to select image: $e',
          isSuccess: false,
        );
      }
    }
  }

  void _removeProfilePicture() {
    AppDataStore.instance.updateCurrentUser(clearPhoto: true);
    UiHelper.showSnackBar(
      context,
      'Profile picture removed.',
      isSuccess: true,
    );
  }

  void _showProfilePictureOptions(bool hasPhoto) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Profile Picture',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _changeProfilePicture();
                },
              ),
              if (hasPhoto)
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.errorLight,
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                  ),
                  title: const Text(
                    'Remove Photo',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _removeProfilePicture();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProfile(UserModel currentUser) async {
    final nameCtrl = TextEditingController(text: currentUser.name);
    final subjectCtrl = TextEditingController(text: currentUser.subject ?? '');
    var dept = currentUser.department;
    var sem = currentUser.semester;
    var sec = currentUser.section;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (modalContext, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(modalContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Profile Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: nameCtrl,
                  label: 'Full Name',
                  prefixIcon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 14),
                if (currentUser.isStudent)
                  AcademicPicker(
                    department: dept,
                    semester: sem,
                    section: sec,
                    onDepartment: (v) => setModalState(() => dept = v),
                    onSemester: (v) => setModalState(() => sem = v),
                    onSection: (v) => setModalState(() => sec = v),
                  )
                else ...[
                  AppDropdown<String>(
                    value: Academic.departments.contains(dept) ? dept : null,
                    label: 'Department',
                    prefixIcon: Icons.account_balance_rounded,
                    isDense: true,
                    items: Academic.departments
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(
                              d,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() => dept = v),
                  ),
                  if (currentUser.isTeacher) ...[
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: subjectCtrl,
                      label: 'Primary Subject',
                      prefixIcon: Icons.book_outlined,
                    ),
                  ],
                ],
                const SizedBox(height: 20),
                AppButton(
                  label: 'Save Changes',
                  height: 50,
                  onPressed: () {
                    AppDataStore.instance.updateCurrentUser(
                      name: nameCtrl.text.trim().isEmpty
                          ? currentUser.name
                          : nameCtrl.text.trim(),
                      department: dept,
                      semester: currentUser.isStudent ? sem : null,
                      section: currentUser.isStudent ? sec : null,
                      subject: currentUser.isTeacher
                          ? subjectCtrl.text.trim()
                          : null,
                    );
                    Navigator.pop(modalContext);
                    if (mounted) {
                      UiHelper.showSnackBar(
                        context,
                        'Profile updated successfully!',
                        isSuccess: true,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    subjectCtrl.dispose();
  }

  Future<void> _logout() async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Confirm Logout',
      message: 'Are you sure you want to log out of StudyMate?',
      confirmLabel: 'Logout',
      isDestructive: true,
    );
    if (!ok) return;

    await StudyMateAuthService.instance.signOut();
    AppDataStore.instance.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final user = store.currentUser;
        if (user == null) {
          return const Scaffold(
            body: Center(child: Text('No user is currently logged in.')),
          );
        }

        final name = user.name.isEmpty ? 'User' : user.name;
        final email = user.email;
        final role = user.role.toUpperCase();
        final department = (user.department ?? '').isEmpty
            ? 'Not set'
            : user.department!;
        final semester =
            user.semester != null ? 'Semester ${user.semester}' : 'Not set';
        final section = (user.section ?? '').isEmpty
            ? 'Not set'
            : 'Section ${user.section}';

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _header(context, user, name, email, role),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _infoCard(
                        title: user.isStudent
                            ? 'Academic Details'
                            : 'Profile Details',
                        onEdit: () => _editProfile(user),
                        children: [
                          _infoRow(Icons.badge_rounded, 'Role', role),
                          _infoRow(
                            Icons.account_balance_rounded,
                            'Department',
                            department,
                          ),
                          if (user.isStudent) ...[
                            _infoRow(
                              Icons.timeline_rounded,
                              'Semester',
                              semester,
                            ),
                            _infoRow(
                              Icons.group_work_rounded,
                              'Section',
                              section,
                            ),
                          ],
                          if (user.isTeacher &&
                              (user.subject ?? '').isNotEmpty)
                            _infoRow(
                              Icons.menu_book_rounded,
                              'Subject',
                              user.subject!,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _infoCard(
                        title: 'Account Settings',
                        children: [
                          _actionTile(
                            icon: Icons.lock_reset_rounded,
                            title: 'Reset Password',
                            subtitle: 'Prepare demo password reset notice',
                            onTap: () {
                              UiHelper.showSnackBar(
                                context,
                                'Demo reset prepared for $email (frontend mode).',
                                isSuccess: true,
                              );
                            },
                          ),
                          _actionTile(
                            icon: Icons.logout_rounded,
                            title: 'Log Out',
                            subtitle: 'Sign out from this device',
                            isDestructive: true,
                            onTap: _logout,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    UserModel user,
    String name,
    String email,
    String role,
  ) {
    final List<Color> gradient = user.isAdmin
        ? [AppColors.adminPrimary, AppColors.adminDark]
        : user.isTeacher
            ? [AppColors.teacherDark, AppColors.teacherDarkEnd]
            : [AppColors.primary, AppColors.primaryDark];
    final photoBytes = user.photoBytes;
    final hasPhoto = photoBytes != null && photoBytes.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 10,
        16,
        28,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.surface,
                  size: 20,
                ),
                onPressed: () => Navigator.pop(context),
              ),
              const Spacer(),
              const Text(
                'My Profile',
                style: TextStyle(
                  color: AppColors.surface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              const SizedBox(width: 40),
            ],
          ),
          const SizedBox(height: 16),
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 46,
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: hasPhoto ? MemoryImage(photoBytes) : null,
                  child: !hasPhoto
                      ? Text(
                          FileHelper.firstInitial(name),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _isUploading
                      ? null
                      : () => _showProfilePictureOptions(hasPhoto),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: _isUploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surface,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_rounded,
                            color: AppColors.surface,
                            size: 16,
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.surface,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: const TextStyle(color: Colors.white70, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              role,
              style: const TextStyle(
                color: AppColors.surface,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard({
    required String title,
    VoidCallback? onEdit,
    required List<Widget> children,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      margin: EdgeInsets.zero,
      borderRadius: 20,
      borderColor: AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              if (onEdit != null)
                GestureDetector(
                  onTap: onEdit,
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          IconBadge(
            icon: icon,
            color: AppColors.textMuted,
            backgroundColor: AppColors.surfaceSoft,
            size: 36,
            iconSize: 18,
            radius: 10,
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? AppColors.error : AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            IconBadge(
              icon: icon,
              color: color,
              size: 40,
              iconSize: 20,
              radius: 12,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDestructive ? color : AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
