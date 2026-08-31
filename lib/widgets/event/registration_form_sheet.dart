import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
import '../../models/event.dart';
import '../../models/form_field_schema.dart';
import '../../services/event_service.dart';
import '../../theme/app_colors.dart';
import '../../main.dart' show supabase;

/// Pop-up formulir pendaftaran dinamis untuk peserta, bergaya Google Forms.
///
/// Merender input berdasarkan `events.form_schema` buatan panitia
/// (short/long text, number, dropdown, radio, checkbox, date, file),
/// lalu merangkum seluruh jawaban menjadi satu Map JSON dan menyimpannya
/// ke `registrations.form_responses`. Berkas tipe `file` diunggah ke
/// Supabase Storage bucket `event-files` dan hanya URL public-nya yang
/// disimpan. Return `true` (lewat [show]) jika peserta berhasil mendaftar.
class RegistrationFormSheet extends StatefulWidget {
  final Event event;

  const RegistrationFormSheet({super.key, required this.event});

  /// Tampilkan bottom sheet dan kembalikan status berhasil daftar.
  static Future<bool> show(BuildContext context, Event event) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RegistrationFormSheet(event: event),
    );
    return result ?? false;
  }

  @override
  State<RegistrationFormSheet> createState() => _RegistrationFormSheetState();
}

class _RegistrationFormSheetState extends State<RegistrationFormSheet> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _submitting = false;

  /// URL public berkas yang sudah terunggah, key = field.name.
  final Map<String, String> _uploadedUrls = {};

  /// Nama asli berkas untuk ditampilkan, key = field.name.
  final Map<String, String> _uploadedNames = {};

  /// Field yang sedang proses upload, key = field.name.
  final Set<String> _uploadingFields = {};

  List<FormFieldSchema> get _fields => widget.event.formSchema;

  String get _formTitle =>
      widget.event.formTitle.isNotEmpty ? widget.event.formTitle : 'Formulir Pendaftaran';

  String get _formDescription => widget.event.formDescription.isNotEmpty
      ? widget.event.formDescription
      : widget.event.title;

  Future<void> _submit() async {
    var responses = <String, dynamic>{};

    if (_fields.isNotEmpty) {
      // Pastikan semua file wajib sudah terunggah sebelum validasi form.
      for (final field in _fields.where((f) => f.isFile && f.required)) {
        if (!_uploadedUrls.containsKey(field.name)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${field.label} wajib diunggah')),
          );
          return;
        }
      }

      final valid = _formKey.currentState?.saveAndValidate() ?? false;
      if (!valid) return;

      responses = _collectResponses();
    }

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi berakhir, silakan login ulang')),
      );
      Navigator.of(context).pop(false);
      return;
    }

    setState(() => _submitting = true);
    try {
      final registered =
          await EventService.registerForEvent(widget.event.id, userId, responses);

      if (!mounted) return;
      if (!registered) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kamu sudah terdaftar di event ini')),
        );
        Navigator.of(context).pop(false);
        return;
      }
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mendaftar: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Rangkum seluruh jawaban (semua variasi tipe field) menjadi satu
  /// Map JSON siap simpan ke kolom `registrations.form_responses`.
  Map<String, dynamic> _collectResponses() {
    final raw = Map<String, dynamic>.from(_formKey.currentState!.value);
    final result = <String, dynamic>{};

    for (final field in _fields) {
      if (field.isFile) {
        final url = _uploadedUrls[field.name];
        if (url != null) {
          result[field.name] = {
            'url': url,
            'name': _uploadedNames[field.name] ?? '',
          };
        }
        continue;
      }

      final value = raw[field.name];
      result[field.name] = _normalizeValue(field, value);
    }
    return result;
  }

  /// Konversi nilai form_builder menjadi tipe JSON yang rapi.
  dynamic _normalizeValue(FormFieldSchema field, dynamic value) {
    if (value == null) return null;
    switch (field.type) {
      case FormFieldType.date:
        return value is DateTime
            ? value.toIso8601String().substring(0, 10)
            : value.toString();
      case FormFieldType.number:
        return num.tryParse(value.toString()) ?? value.toString();
      case FormFieldType.checkbox:
        return (value as List).map((e) => e.toString()).toList();
      default:
        return value.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: context.border, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── Handle ───
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 20, 8),
                child: _fields.isEmpty
                    ? _buildEmptySchemaInfo()
                    : FormBuilder(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeaderCard(),
                            const SizedBox(height: 16),
                            for (final field in _fields) ...[
                              _buildFieldCard(field),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
              ),
            ),
            // ─── Tombol Submit ───
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                8,
                24,
                MediaQuery.paddingOf(context).bottom + 20,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.buttonGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      disabledBackgroundColor: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _fields.isEmpty ? 'Daftar Sekarang' : 'Kirim Pendaftaran',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    return BoxDecoration(
      color: context.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: context.border, width: 1),
      boxShadow: [
        BoxShadow(
          color: context.shadowColor(),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  /// Header card ala Google Forms: judul form + deskripsi singkat.
  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.edit_document,
                  size: 18,
                  color: AppColors.accentBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _formTitle,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (_formDescription.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _formDescription,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: context.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: context.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Tanda * berarti wajib diisi',
                style: TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Info ketika panitia tidak membuat custom form sama sekali.
  Widget _buildEmptySchemaInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.secondaryBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.border, width: 1),
      ),
      child: Column(
        children: [
          Icon(
            Icons.how_to_reg_outlined,
            size: 36,
            color: AppColors.success,
          ),
          const SizedBox(height: 10),
          Text(
            'Kamu akan mendaftar ke event ini.\nTidak ada data tambahan yang perlu diisi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldCard(FormFieldSchema field) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(field),
          const SizedBox(height: 10),
          _buildInput(field),
        ],
      ),
    );
  }

  /// Label pertanyaan dengan indikator bintang merah (*) jika wajib isi.
  Widget _buildLabel(FormFieldSchema field) {
    return Text.rich(
      TextSpan(
        text: field.label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
        children: [
          if (field.required)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInput(FormFieldSchema field) {
    switch (field.type) {
      case FormFieldType.shortText:
        return FormBuilderTextField(
          name: field.name,
          keyboardType: TextInputType.text,
          decoration: _inputDecoration('Jawaban singkat'),
          validator: field.validateValue,
        );

      case FormFieldType.longText:
        return FormBuilderTextField(
          name: field.name,
          maxLines: 4,
          minLines: 3,
          keyboardType: TextInputType.multiline,
          decoration: _inputDecoration('Jawaban panjang'),
          validator: field.validateValue,
        );

      case FormFieldType.number:
        return FormBuilderTextField(
          name: field.name,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _inputDecoration('Masukkan angka'),
          validator: field.validateValue,
        );

      case FormFieldType.dropdown:
        if (field.options.isEmpty) {
          return _unsupportedHint('Opsi belum diatur panitia');
        }
        return FormBuilderDropdown<String>(
          name: field.name,
          isExpanded: true,
          decoration: _inputDecoration('Pilih salah satu'),
          items: field.options
              .map(
                (o) => DropdownMenuItem(
                  value: o,
                  child: Text(o, style: const TextStyle(fontSize: 14)),
                ),
              )
              .toList(),
          validator: field.validateValue,
        );

      case FormFieldType.radio:
        if (field.options.isEmpty) {
          return _unsupportedHint('Opsi belum diatur panitia');
        }
        return FormBuilderRadioGroup<String>(
          name: field.name,
          orientation: OptionsOrientation.vertical,
          decoration: _groupDecoration(),
          options: field.options
              .map((o) => FormBuilderFieldOption<String>(
                    value: o,
                    child: Text(o, style: const TextStyle(fontSize: 14)),
                  ))
              .toList(),
          validator: field.validateValue,
        );

      case FormFieldType.checkbox:
        if (field.options.isEmpty) {
          return _unsupportedHint('Opsi belum diatur panitia');
        }
        return FormBuilderCheckboxGroup<String>(
          name: field.name,
          orientation: OptionsOrientation.vertical,
          decoration: _groupDecoration(),
          options: field.options
              .map((o) => FormBuilderFieldOption<String>(
                    value: o,
                    child: Text(o, style: const TextStyle(fontSize: 14)),
                  ))
              .toList(),
          validator: field.validateValue,
        );

      case FormFieldType.date:
        return FormBuilderDateTimePicker(
          name: field.name,
          inputType: InputType.date,
          initialDate: DateTime.now(),
          firstDate: DateTime(1900),
          lastDate: DateTime(2100),
          decoration: _inputDecoration('Pilih tanggal'),
          validator: field.validateValue,
        );

      case FormFieldType.file:
        return _buildFileField(field);
    }
  }

  Widget _unsupportedHint(String message) {
    return Text(
      message,
      style: TextStyle(fontSize: 12.5, color: context.textSecondary),
    );
  }

  /// Field upload berkas: pilih PDF/gambar, unggah ke Supabase Storage
  /// bucket `event-files`, lalu simpan URL public-nya ke form_responses.
  Widget _buildFileField(FormFieldSchema field) {
    final url = _uploadedUrls[field.name];
    final fileName = _uploadedNames[field.name];
    final uploading = _uploadingFields.contains(field.name);

    if (uploading) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _fileBoxDecoration(),
        child: const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            SizedBox(width: 12),
            Text(
              'Mengunggah berkas...',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (url != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: _fileBoxDecoration(success: true),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 20,
              color: AppColors.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                fileName ?? 'Berkas terunggah',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.error,
              ),
              onPressed: () => setState(() {
                _uploadedUrls.remove(field.name);
                _uploadedNames.remove(field.name);
              }),
              tooltip: 'Hapus berkas',
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _pickAndUploadFile(field),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _fileBoxDecoration(),
          child: Column(
            children: [
              const Icon(
                Icons.upload_file_outlined,
                size: 28,
                color: AppColors.softBlue,
              ),
              const SizedBox(height: 8),
              Text(
                'Ketuk untuk memilih berkas',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Format PDF atau gambar (JPG/PNG)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _fileBoxDecoration({bool success = false}) {
    return BoxDecoration(
      color: success
          ? AppColors.success.withValues(alpha: 0.06)
          : context.secondaryBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: success
            ? AppColors.success.withValues(alpha: 0.4)
            : context.border,
        width: 1.2,
      ),
    );
  }

  Future<void> _pickAndUploadFile(FormFieldSchema field) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi berakhir, silakan login ulang')),
      );
      return;
    }

    final source = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Dari Galeri'),
              onTap: () => Navigator.of(sheetContext).pop('gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.of(sheetContext).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Berkas PDF'),
              onTap: () => Navigator.of(sheetContext).pop('pdf'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    String? name;
    Uint8List? bytes;

    try {
      if (source == 'pdf') {
        final picked = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          withData: true,
        );
        final file = picked?.files.single;
        if (file?.bytes != null) {
          name = file!.name;
          bytes = file.bytes;
        }
      } else {
        final picked = await ImagePicker().pickImage(
          source:
              source == 'camera' ? ImageSource.camera : ImageSource.gallery,
          imageQuality: 80,
        );
        if (picked != null) {
          name = picked.name;
          bytes = await picked.readAsBytes();
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengambil berkas')),
      );
      return;
    }

    if (bytes == null || !mounted) return;

    setState(() => _uploadingFields.add(field.name));
    try {
      final ext = (name?.split('.').last.toLowerCase()) ?? 'jpg';
      final storageName =
          '${widget.event.id}_${userId}_${field.name}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await supabase.storage.from('event-files').uploadBinary(
            storageName,
            bytes,
            fileOptions: FileOptions(contentType: _mimeType(ext)),
          );

      final publicUrl =
          supabase.storage.from('event-files').getPublicUrl(storageName);

      if (!mounted) return;
      setState(() {
        _uploadedUrls[field.name] = publicUrl;
        _uploadedNames[field.name] = name ?? storageName;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah berkas: $e')),
      );
    } finally {
      if (mounted) setState(() => _uploadingFields.remove(field.name));
    }
  }

  static String _mimeType(String ext) {
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  InputDecoration _groupDecoration() {
    return InputDecoration(
      filled: false,
      contentPadding: EdgeInsets.zero,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorStyle: const TextStyle(color: AppColors.error, fontSize: 12),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.placeholderColor, fontSize: 13),
      filled: true,
      fillColor: context.secondaryBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: context.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: context.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accentBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
    );
  }
}
