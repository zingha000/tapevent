/// Tipe input yang didukung untuk custom form pendaftaran.
enum FormFieldType {
  shortText,
  longText,
  number,
  dropdown,
  radio,
  checkbox,
  date,
  file,
}

extension FormFieldTypeX on FormFieldType {
  /// Tipe yang butuh daftar opsi pilihan.
  bool get hasOptions =>
      this == FormFieldType.dropdown ||
      this == FormFieldType.radio ||
      this == FormFieldType.checkbox;

  /// Tipe yang menyimpan berkas ke Supabase Storage.
  bool get isFile => this == FormFieldType.file;
}

class FormFieldSchema {
  final String name;
  final String label;
  final FormFieldType type;
  final bool required;
  final List<String> options;

  const FormFieldSchema({
    required this.name,
    required this.label,
    this.type = FormFieldType.shortText,
    this.required = false,
    this.options = const [],
  });

  /// Tipe yang butuh daftar opsi pilihan (editor + validator).
  bool get hasOptions => type.hasOptions;

  /// Tipe yang menyimpan berkas ke Supabase Storage.
  bool get isFile => type.isFile;

  factory FormFieldSchema.fromJson(Map<String, dynamic> json) {
    return FormFieldSchema(
      name: (json['name'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      type: _typeFromString(json['type'] as String?),
      required: json['required'] == true,
      options: ((json['options'] as List?) ?? const [])
          .map((o) => o.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'label': label,
      'type': _typeToString(type),
      'required': required,
      if (hasOptions) 'options': options,
    };
  }

  static List<FormFieldSchema> listFromJson(dynamic json) {
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(FormFieldSchema.fromJson)
        .toList();
  }

  static dynamic listToJson(List<FormFieldSchema>? fields) {
    if (fields == null) return null;
    if (fields.isEmpty) return null;
    return fields.map((f) => f.toJson()).toList();
  }

  static FormFieldType _typeFromString(String? value) {
    switch (value) {
      case 'short_text':
      case 'text': // kompatibel dengan data lama
        return FormFieldType.shortText;
      case 'long_text':
        return FormFieldType.longText;
      case 'number':
        return FormFieldType.number;
      case 'dropdown':
        return FormFieldType.dropdown;
      case 'radio':
        return FormFieldType.radio;
      case 'checkbox':
        return FormFieldType.checkbox;
      case 'date':
        return FormFieldType.date;
      case 'file':
        return FormFieldType.file;
      default:
        return FormFieldType.shortText;
    }
  }

  static String _typeToString(FormFieldType type) {
    switch (type) {
      case FormFieldType.shortText:
        return 'short_text';
      case FormFieldType.longText:
        return 'long_text';
      case FormFieldType.number:
        return 'number';
      case FormFieldType.dropdown:
        return 'dropdown';
      case FormFieldType.radio:
        return 'radio';
      case FormFieldType.checkbox:
        return 'checkbox';
      case FormFieldType.date:
        return 'date';
      case FormFieldType.file:
        return 'file';
    }
  }

  // ─── Validator pendukung ───

  /// Pesan error ketika field wajib tidak diisi.
  String get requiredMessage {
    switch (type) {
      case FormFieldType.dropdown:
      case FormFieldType.radio:
      case FormFieldType.date:
        return '$label wajib dipilih';
      case FormFieldType.checkbox:
        return '$label wajib dipilih minimal satu';
      case FormFieldType.file:
        return '$label wajib diunggah';
      default:
        return '$label wajib diisi';
    }
  }

  /// Validasi nilai mentah dari form_builder (bisa String, num, DateTime,
  /// List, atau null). Return pesan error atau null jika valid.
  String? validateValue(dynamic value) {
    final isEmpty =
        value == null ||
        (value is String && value.trim().isEmpty) ||
        (value is List && value.isEmpty);

    if (isEmpty) return required ? requiredMessage : null;

    if (type == FormFieldType.number) {
      final raw = value is List ? value.first : value;
      if (num.tryParse(raw.toString()) == null) {
        return 'Masukkan angka yang valid';
      }
    }
    return null;
  }
}

/// Dokumen lengkap formulir: header (judul & deskripsi) + daftar field.
///
/// Disimpan ke kolom JSONB `events.form_schema` dalam bentuk object
/// `{title, description, fields}`. Format lama (berupa List field saja)
/// tetap bisa dibaca agar data existing tidak rusak.
class FormSchemaDocument {
  final String title;
  final String description;
  final List<FormFieldSchema> fields;

  const FormSchemaDocument({
    this.title = '',
    this.description = '',
    this.fields = const [],
  });

  factory FormSchemaDocument.fromDynamic(dynamic json) {
    if (json is Map<String, dynamic>) {
      return FormSchemaDocument(
        title: (json['title'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        fields: FormFieldSchema.listFromJson(json['fields']),
      );
    }
    // Format lama: langsung list of field.
    return FormSchemaDocument(fields: FormFieldSchema.listFromJson(json));
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'fields': fields.map((f) => f.toJson()).toList(),
    };
  }

  /// Null jika tidak ada field sama sekali (dipakai untuk menghapus form).
  dynamic toDbValue() => fields.isEmpty ? null : toJson();
}
