import 'package:flutter/material.dart';
import '../models/event.dart';
import '../models/form_field_schema.dart';
import '../services/event_service.dart';
import '../theme/app_colors.dart';
import '../widgets/event/form_builder_editor.dart';

/// Halaman khusus panitia untuk menyusun formulir pendaftaran event.
///
/// Dibuka dari halaman Kelola Event lewat tombol "Formulir Pendaftaran".
/// Hasil susunan field disimpan ke kolom `events.form_schema`.
/// Pop (return) berupa [List<FormFieldSchema>] terbaru agar pemanggil
/// bisa memperbarui state event-nya.
class FormBuilderScreen extends StatefulWidget {
  final Event event;

  const FormBuilderScreen({super.key, required this.event});

  @override
  State<FormBuilderScreen> createState() => _FormBuilderScreenState();
}

class _FormBuilderScreenState extends State<FormBuilderScreen> {
  final _editorKey = GlobalKey<FormBuilderEditorState>();
  bool _saving = false;

  Future<void> _save() async {
    final doc = _editorKey.currentState?.validateAndGetDocument();
    if (doc == null) return;

    setState(() => _saving = true);
    try {
      await EventService.updateEvent(widget.event.id, {
        'form_schema': doc.toDbValue(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            doc.fields.isEmpty
                ? 'Formulir pendaftaran dihapus'
                : 'Formulir pendaftaran tersimpan (${doc.fields.length} field)',
          ),
        ),
      );
      Navigator.of(context).pop(doc);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasForm = widget.event.formSchema.isNotEmpty;

    return Scaffold(
      backgroundColor: context.pageScaffoldColor,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.accentPink, AppColors.accentBlue],
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              12,
              MediaQuery.paddingOf(context).top + 8,
              20,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasForm ? 'Edit Form' : 'Buat Form',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Formulir Pendaftaran',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: context.cardDecoration,
                  child: FormBuilderEditor(
                    key: _editorKey,
                    initialDocument: FormSchemaDocument(
                      title: widget.event.formTitle,
                      description: widget.event.formDescription,
                      fields: widget.event.formSchema,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.save_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                      label: Text(
                        hasForm ? 'Simpan Perubahan' : 'Simpan Formulir',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Peserta akan mengisi form ini saat mendaftar lewat aplikasi',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
