import 'package:flutter/material.dart';
import '../../models/form_field_schema.dart';
import '../../theme/app_colors.dart';

/// Widget editor custom form pendaftaran untuk panitia, bergaya Google Forms.
///
/// Terdiri dari header card (judul & deskripsi form) dan satu card putih
/// terpisah untuk tiap field. Panitia bisa memilih 8 tipe input, mengatur
/// opsi pilihan secara dinamis (dropdown/radio/checkbox), serta toggle
/// "Wajib isi" di kanan bawah tiap card.
/// Hasil akhirnya berupa [FormSchemaDocument] yang disimpan ke kolom
/// `events.form_schema`.
class FormBuilderEditor extends StatefulWidget {
  final FormSchemaDocument initialDocument;

  const FormBuilderEditor({
    super.key,
    this.initialDocument = const FormSchemaDocument(),
  });

  @override
  State<FormBuilderEditor> createState() => FormBuilderEditorState();
}

class FormBuilderEditorState extends State<FormBuilderEditor> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  final List<_FieldDraft> _drafts = [];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialDocument.title);
    _descriptionController =
        TextEditingController(text: widget.initialDocument.description);
    for (final f in widget.initialDocument.fields) {
      _drafts.add(_FieldDraft.fromSchema(f));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  void _addField() {
    setState(() => _drafts.add(_FieldDraft()));
  }

  void _removeField(int index) {
    setState(() {
      _drafts[index].dispose();
      _drafts.removeAt(index);
    });
  }

  void _duplicateField(int index) {
    setState(() {
      final source = _drafts[index];
      final copy = _FieldDraft(
        type: source.type,
        isRequired: source.isRequired,
        initialLabel: '${source.labelController.text} (salinan)',
      );
      for (final c in source.optionControllers) {
        copy.optionControllers.add(TextEditingController(text: c.text));
      }
      _drafts.insert(index + 1, copy);
    });
  }

  static String _typeLabel(FormFieldType type) {
    switch (type) {
      case FormFieldType.shortText:
        return 'Teks Pendek';
      case FormFieldType.longText:
        return 'Teks Panjang (Paragraf)';
      case FormFieldType.number:
        return 'Angka';
      case FormFieldType.dropdown:
        return 'Dropdown';
      case FormFieldType.radio:
        return 'Pilihan Ganda';
      case FormFieldType.checkbox:
        return 'Kotak Centang';
      case FormFieldType.date:
        return 'Tanggal';
      case FormFieldType.file:
        return 'Upload Berkas (PDF/Gambar)';
    }
  }

  static IconData _typeIcon(FormFieldType type) {
    switch (type) {
      case FormFieldType.shortText:
        return Icons.text_fields_rounded;
      case FormFieldType.longText:
        return Icons.subject_rounded;
      case FormFieldType.number:
        return Icons.pin_rounded;
      case FormFieldType.dropdown:
        return Icons.arrow_drop_down_circle_outlined;
      case FormFieldType.radio:
        return Icons.radio_button_checked_outlined;
      case FormFieldType.checkbox:
        return Icons.check_box_outline_blank_rounded;
      case FormFieldType.date:
        return Icons.calendar_today_outlined;
      case FormFieldType.file:
        return Icons.upload_file_outlined;
    }
  }

  /// Validasi seluruh draft lalu susun [FormSchemaDocument] siap simpan.
  /// Return null jika masih ada input yang tidak valid
  /// (pesan error sudah ditampilkan lewat SnackBar).
  FormSchemaDocument? validateAndGetDocument() {
    var hasError = false;
    void showError(String msg) {
      hasError = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }

    final result = <FormFieldSchema>[];
    final usedNames = <String>{};

    for (var i = 0; i < _drafts.length; i++) {
      final d = _drafts[i];
      final label = d.labelController.text.trim();

      if (label.isEmpty) {
        showError('Nama field pada card ke-${i + 1} belum diisi');
        return null;
      }

      if (d.type.hasOptions) {
        final options = _optionsOf(d);
        final minOptions = d.type == FormFieldType.checkbox ? 1 : 2;
        if (options.length < minOptions) {
          showError(
            '"$label" butuh minimal $minOptions opsi pilihan',
          );
          return null;
        }
      }

      var name = _slugify(label);
      var counter = 2;
      while (usedNames.contains(name)) {
        name = '${_slugify(label)}_$counter';
        counter++;
      }
      usedNames.add(name);

      result.add(FormFieldSchema(
        name: name,
        label: label,
        type: d.type,
        required: d.isRequired,
        options: d.type.hasOptions ? _optionsOf(d) : const [],
      ));
    }

    if (hasError) return null;
    return FormSchemaDocument(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      fields: result,
    );
  }

  static List<String> _optionsOf(_FieldDraft d) => d.optionControllers
      .map((c) => c.text.trim())
      .where((o) => o.isNotEmpty)
      .toList();

  /// Ubah label menjadi key yang aman untuk JSON, misal:
  /// "Nomor HP" -> "nomor_hp"
  static String _slugify(String label) {
    final slug = label
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return slug.isEmpty ? 'field' : slug;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Susun Formulir',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildHeaderCard(),
        const SizedBox(height: 14),
        if (_drafts.isEmpty) _buildEmptyInfo(),
        for (var i = 0; i < _drafts.length; i++) ...[
          _buildFieldCard(i),
          const SizedBox(height: 14),
        ],
        _buildAddFieldButton(),
        const SizedBox(height: 6),
        Text(
          'Jawaban peserta akan tersimpan otomatis di aplikasi (tanpa Google Form).',
          style: TextStyle(
            fontSize: 11,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }

  /// Decorasi card putih ala Google Forms: permukaan terang, border halus,
  /// dan shadow tipis di bawah card.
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

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _titleController,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
            decoration: _underlineDecoration('Judul Formulir', bold: true),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _descriptionController,
            maxLines: null,
            style: TextStyle(
              fontSize: 13,
              color: context.textSecondary,
            ),
            decoration: _underlineDecoration('Deskripsi formulir (opsional)'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.secondaryBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        children: [
          Icon(
            Icons.dynamic_form_outlined,
            size: 28,
            color: context.textSecondary,
          ),
          const SizedBox(height: 8),
          Text(
            'Belum ada pertanyaan. Ketuk "Tambah Field" untuk menyusun\nformulir pendaftaran peserta.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddFieldButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _addField,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: context.secondaryBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.accentBlue.withValues(alpha: 0.35),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.add_circle_outline_rounded,
                size: 20,
                color: AppColors.accentBlue,
              ),
              const SizedBox(width: 8),
              Text(
                'Tambah Field',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldCard(int index) {
    final d = _drafts[index];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Baris atas: ikon tipe + tombol hapus ───
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.accentBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _typeIcon(d.type),
                  size: 16,
                  color: AppColors.accentBlue,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.copy_rounded,
                  size: 19,
                  color: context.textSecondary,
                ),
                onPressed: () => _duplicateField(index),
                tooltip: 'Duplikat field',
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.error,
                ),
                onPressed: () => _removeField(index),
                tooltip: 'Hapus field',
              ),
            ],
          ),
          // ─── Nama field (gaya underline Google Forms) ───
          TextField(
            controller: d.labelController,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
            decoration: _underlineDecoration('Nama pertanyaan'),
          ),
          const SizedBox(height: 10),
          // ─── Pemilih tipe input ───
          DropdownButtonFormField<FormFieldType>(
            initialValue: d.type,
            decoration: _decoration('Tipe jawaban'),
            isExpanded: true,
            items: FormFieldType.values
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Row(
                      children: [
                        Icon(_typeIcon(t),
                            size: 17, color: context.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _typeLabel(t),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (t) =>
                setState(() => d.type = t ?? FormFieldType.shortText),
          ),
          // ─── Editor opsi untuk dropdown/radio/checkbox ───
          if (d.type.hasOptions) ...[
            const SizedBox(height: 12),
            Text(
              'Opsi Pilihan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            for (var oi = 0; oi < d.optionControllers.length; oi++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(
                      d.type == FormFieldType.checkbox
                          ? Icons.check_box_outline_blank_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: context.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: d.optionControllers[oi],
                        style: TextStyle(
                          fontSize: 13,
                          color: context.textPrimary,
                        ),
                        decoration:
                            _underlineDecoration('Opsi ${oi + 1}'),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                      onPressed: () => setState(() => d.removeOption(oi)),
                      tooltip: 'Hapus opsi',
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => d.addOption()),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Tambah Opsi'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentBlue,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          // ─── Info khusus tipe file ───
          if (d.type.isFile) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.softBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: AppColors.softBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Peserta dapat mengunggah berkas PDF atau gambar.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // ─── Footer: duplikat kiri, toggle wajib kanan ───
          const Divider(height: 20, thickness: 1),
          Row(
            children: [
              const Spacer(),
              Text(
                'Wajib isi',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
              Switch(
                value: d.isRequired,
                activeThumbColor: AppColors.primary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (v) => setState(() => d.isRequired = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _underlineDecoration(String hint, {bool bold = false}) {
    final hintColor = bold ? context.placeholderColor : context.textSecondary;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: hintColor,
        fontSize: bold ? 21 : 13,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
      filled: true,
      fillColor: context.surface,
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      border: UnderlineInputBorder(
        borderSide: BorderSide(color: context.border),
      ),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: context.border),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.accentBlue, width: 1.5),
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.textSecondary, fontSize: 13),
      filled: true,
      fillColor: context.secondaryBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.accentBlue, width: 1.5),
      ),
    );
  }
}

/// State internal satu field pada builder.
class _FieldDraft {
  final TextEditingController labelController;
  FormFieldType type;
  bool isRequired;
  final List<TextEditingController> optionControllers;

  _FieldDraft({
    String initialLabel = '',
    this.type = FormFieldType.shortText,
    this.isRequired = false,
  }) : labelController = TextEditingController(text: initialLabel),
       optionControllers = [];

  factory _FieldDraft.fromSchema(FormFieldSchema schema) {
    final d = _FieldDraft(
      initialLabel: schema.label,
      type: schema.type,
      isRequired: schema.required,
    );
    if (schema.hasOptions) {
      for (final opt in schema.options) {
        d.optionControllers.add(TextEditingController(text: opt));
      }
      while (d.optionControllers.length < 2) {
        d.optionControllers.add(TextEditingController());
      }
    }
    return d;
  }

  void addOption() => optionControllers.add(TextEditingController());

  void removeOption(int index) {
    optionControllers[index].dispose();
    optionControllers.removeAt(index);
  }

  void dispose() {
    labelController.dispose();
    for (final c in optionControllers) {
      c.dispose();
    }
  }
}
