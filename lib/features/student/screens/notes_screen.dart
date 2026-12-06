import 'dart:convert';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart' show OpenFilex, ResultType;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _query = '';
  String? _openingId;

  Future<void> _openPdf(Map<String, dynamic> note) async {
    final id = note['noteId'].toString();
    setState(() => _openingId = id);

    try {
      final snap =
          await SupabaseDatabase.instance.ref('noteFiles/$id/data').get();
      final b64 = snap.value?.toString();
      if (b64 == null || b64.isEmpty) {
        if (mounted) {
          UiHelper.showSnackBar(context, 'This file is no longer available.');
        }
        return;
      }

      if (kIsWeb) {
        final bytes = base64Decode(b64);
        final pdfDoc = await PdfDocument.openData(bytes);
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) {
            final controller = PdfControllerPinch(
              document: Future.value(pdfDoc),
            );
            return Dialog(
              backgroundColor: AppColors.surface,
              insetPadding: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: SizedBox(
                width: 700,
                height: 800,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              note['title']?.toString() ?? 'Note PDF',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(child: PdfViewPinch(controller: controller)),
                  ],
                ),
              ),
            );
          },
        );
        return;
      }

      final dir = await getTemporaryDirectory();
      final rawName = (note['fileName'] ?? '$id.pdf').toString();
      final safeName = rawName.replaceAll(RegExp(r'[^\w.\- ]'), '_');
      final file = File('${dir.path}/$safeName');
      await file.writeAsBytes(base64Decode(b64), flush: true);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not open the PDF: ${result.message}',
        );
      }
    } catch (e) {
      if (mounted) UiHelper.showSnackBar(context, 'Could not open the PDF: $e');
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Notes',
            icon: Icons.sticky_note_2_rounded,
            bottom: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search notes, courses, teachers...',
                hintStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: user == null
                ? const EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Please log in again',
                    message: 'Your session has expired.',
                  )
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance
                        .ref('users/${user.uid}')
                        .onValue,
                    builder: (context, profileSnap) {
                      if (!profileSnap.hasData) return const LoadingState();
                      final raw = profileSnap.data!.snapshot.value;
                      final profile = raw is Map
                          ? Map<String, dynamic>.from(raw)
                          : <String, dynamic>{};

                      if (!hasAcademicProfile(profile)) {
                        return const EmptyState(
                          icon: Icons.info_outline_rounded,
                          title: 'Complete your profile',
                          message:
                              'Add your department, semester and section on the dashboard to see your notes.',
                        );
                      }
                      return _notesList(profile);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _notesList(Map<String, dynamic> profile) {
    return StreamBuilder<DatabaseEvent>(
      stream: SupabaseDatabase.instance.ref('notes').onValue,
      builder: (context, snap) {
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Unable to load notes',
            message: '${snap.error}',
          );
        }
        if (!snap.hasData) return const LoadingState();

        final raw = snap.data!.snapshot.value;
        final notes = <Map<String, dynamic>>[];
        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is Map) {
              final n = Map<String, dynamic>.from(value);
              n['noteId'] = n['noteId'] ?? key;
              if (matchesAcademic(n, profile)) notes.add(n);
            }
          });
        }

        notes.sort((a, b) {
          final x = DateFormatter.parse(a['createdAt']);
          final y = DateFormatter.parse(b['createdAt']);
          if (x == null || y == null) return 0;
          return y.compareTo(x);
        });

        final q = _query.trim().toLowerCase();
        final filtered = q.isEmpty
            ? notes
            : notes.where((n) {
                return (n['title'] ?? '').toString().toLowerCase().contains(q) ||
                    (n['courseName'] ?? '')
                        .toString()
                        .toLowerCase()
                        .contains(q) ||
                    (n['teacherName'] ?? '')
                        .toString()
                        .toLowerCase()
                        .contains(q);
              }).toList();

        if (notes.isEmpty) {
          return const EmptyState(
            icon: Icons.sticky_note_2_rounded,
            title: 'No notes yet',
            message: 'Notes your teachers post for your section will appear here.',
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${filtered.length} note${filtered.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matches',
                  message: 'Try a different title, course or teacher.',
                ),
              )
            else
              ...filtered.map(_noteCard),
          ],
        );
      },
    );
  }

  Widget _noteCard(Map<String, dynamic> n) {
    final title = (n['title'] ?? 'Untitled').toString();
    final course = (n['courseName'] ?? '').toString();
    final teacher = (n['teacherName'] ?? '').toString();
    final content = (n['content'] ?? '').toString();
    final hasFile = n['hasFile'] == true;
    final createdAt = DateFormatter.parse(n['createdAt']);

    return AppCard(
      padding: const EdgeInsets.all(15),
      onTap: () => _showNote(n),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: hasFile
                ? Icons.picture_as_pdf_rounded
                : Icons.sticky_note_2_rounded,
            color: AppColors.pink,
            backgroundColor: AppColors.pinkLight,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (course.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      course,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (content.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  [
                    if (teacher.isNotEmpty) teacher,
                    if (createdAt != null) DateFormatter.fullDate(createdAt),
                    if (hasFile) 'PDF attached',
                  ].join('  •  '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showNote(Map<String, dynamic> n) {
    final title = (n['title'] ?? 'Untitled').toString();
    final course = (n['courseName'] ?? '').toString();
    final teacher = (n['teacherName'] ?? '').toString();
    final content = (n['content'] ?? '').toString();
    final hasFile = n['hasFile'] == true;
    final fileName = (n['fileName'] ?? 'document.pdf').toString();
    final size = n['fileSize'];
    final createdAt = DateFormatter.parse(n['createdAt']);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.all(22),
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (course.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  course,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                [
                  if (teacher.isNotEmpty) teacher,
                  if (createdAt != null) DateFormatter.fullDate(createdAt),
                ].join('  •  '),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              if (content.isNotEmpty)
                Text(
                  content,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
              if (hasFile) ...[
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: AppColors.errorDark,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (size is int)
                              Text(
                                FileHelper.formatSize(size),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Open PDF',
                  icon: Icons.open_in_new_rounded,
                  height: 50,
                  borderRadius: 14,
                  isLoading: _openingId == n['noteId'].toString(),
                  onPressed: () => _openPdf(n),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
