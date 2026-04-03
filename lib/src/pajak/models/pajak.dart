// [FILE: lib/src/pajak/models/pajak.dart]
// Master Pajak — matches backend pajakModel.js schema

class Pajak {
  final String? id;
  final String? tenantID;
  final String namaPajak;
  final double tarifPajak;
  final String? akunPajakID;
  final bool tipePajak;           // true = Per Produk, false = Per Transaksi
  final int modelPerhitungan;    // 1=Inclusive, 2=Exclusive, 3=Compound
  final bool statusPajak;
  final int prioritas;           // 1 atau 2
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Pajak({
    this.id,
    this.tenantID,
    required this.namaPajak,
    required this.tarifPajak,
    this.akunPajakID,
    this.tipePajak = true,
    required this.modelPerhitungan,
    this.statusPajak = true,
    required this.prioritas,
    this.createdAt,
    this.updatedAt,
  });

  // ─── Label helpers ───
  String get modelLabel {
    switch (modelPerhitungan) {
      case 1: return 'Inclusive';
      case 2: return 'Exclusive';
      case 3: return 'Compound';
      default: return 'Unknown';
    }
  }

  String get modelLabelId {
    switch (modelPerhitungan) {
      case 1:
        return 'Inklusif';
      case 2:
        return 'Add-on';
      case 3:
        return 'Compound';
      default:
        return 'Unknown';
    }
  }

  String get tipePajakDescription => tipePajak
      ? 'Diterapkan ke setiap item produk yang memakai pajak ini.'
      : 'Diterapkan sekali pada total transaksi, bukan per item produk.';

  String get modelDescription {
    switch (modelPerhitungan) {
      case 1:
        return 'Pajak sudah termasuk di dalam harga jual yang tampil.';
      case 2:
        return 'Pajak ditambahkan di luar harga dasar saat transaksi.';
      case 3:
        return 'Pajak dihitung dari nominal yang sudah kena pajak sebelumnya.';
      default:
        return 'Model perhitungan belum diketahui.';
    }
  }

  String get prioritasLabel => 'P$prioritas';
  String get tipePajakLabel => tipePajak ? 'Per Produk' : 'Per Transaksi';
  String get statusLabel => statusPajak ? 'Aktif' : 'Non-Aktif';
  String get tarifLabel => '${tarifPajak.toStringAsFixed(tarifPajak.truncateToDouble() == tarifPajak ? 0 : 1)}%';

  // ─── JSON Serialization ───
  factory Pajak.fromJson(Map<String, dynamic> json) {
    return Pajak(
      id: json['_id'] as String?,
      tenantID: _extractId(json['tenantID']),
      namaPajak: json['namaPajak'] as String? ?? '',
      tarifPajak: (json['tarifPajak'] as num?)?.toDouble() ?? 0,
      akunPajakID: _extractId(json['akunPajakID']),
      tipePajak: json['tipePajak'] as bool? ?? true,
      modelPerhitungan: json['modelPerhitungan'] as int? ?? 2,
      statusPajak: json['statusPajak'] as bool? ?? true,
      prioritas: json['prioritas'] as int? ?? 1,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'namaPajak': namaPajak,
      'tarifPajak': tarifPajak,
      'modelPerhitungan': modelPerhitungan,
      'prioritas': prioritas,
      'tipePajak': tipePajak,
      'statusPajak': statusPajak,
    };
    if (tenantID != null) map['tenantID'] = tenantID;
    if (akunPajakID != null) map['akunPajakID'] = akunPajakID;
    return map;
  }

  /// Copy with modified fields
  Pajak copyWith({
    String? id,
    String? tenantID,
    String? namaPajak,
    double? tarifPajak,
    String? akunPajakID,
    bool? tipePajak,
    int? modelPerhitungan,
    bool? statusPajak,
    int? prioritas,
  }) {
    return Pajak(
      id: id ?? this.id,
      tenantID: tenantID ?? this.tenantID,
      namaPajak: namaPajak ?? this.namaPajak,
      tarifPajak: tarifPajak ?? this.tarifPajak,
      akunPajakID: akunPajakID ?? this.akunPajakID,
      tipePajak: tipePajak ?? this.tipePajak,
      modelPerhitungan: modelPerhitungan ?? this.modelPerhitungan,
      statusPajak: statusPajak ?? this.statusPajak,
      prioritas: prioritas ?? this.prioritas,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  String toString() => 'Pajak($namaPajak, $tarifLabel, $modelLabel)';

  // Helper: extract _id from String or Object
  static String? _extractId(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    if (value is Map<String, dynamic>) return value['_id'] as String?;
    return null;
  }
}
