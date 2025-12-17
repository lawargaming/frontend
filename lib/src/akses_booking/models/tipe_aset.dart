import 'package:json_annotation/json_annotation.dart';
import 'tarif.dart'; // Import Tarif agar bisa diparsing


String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable(explicitToJson: true)
class TipeAset {
  final String? id;
  final String tenantID;
  final String namaTipeAset;
  final String? deskripsi;
  final List<Tarif> listTarif;

  TipeAset({
    this.id,
    required this.tenantID,
    required this.namaTipeAset,
    this.deskripsi,
    this.listTarif = const [],
  });

  // Factory Manual yang "Tahan Banting"
  factory TipeAset.fromJson(Map<String, dynamic> json) {

    // Helper: Parsing ID (bisa string "123" atau object {"_id": "123"})
    String parseId(dynamic val) {
      if (val is String) return val;
      if (val is Map && val['_id'] != null) return val['_id'].toString();
      return '';
    }

    // Parsing List Tarif dengan Error Handling per Item
    List<Tarif> parsedTarif = [];
    if (json['listTarif'] != null && json['listTarif'] is List) {
      for (var item in json['listTarif']) {
        try {
          if (item is Map<String, dynamic>) {
            parsedTarif.add(Tarif.fromJson(item));
          }
        } catch (e) {
          print("⚠️ Skip tarif error di TipeAset: $e");
        }
      }
    }

    return TipeAset(
      // MongoDB pakai _id, Flutter pakai id. Kita handle keduanya.
      id: json['_id'] ?? json['id'],

      // Handle TenantID yang mungkin dipopulate backend
      tenantID: parseId(json['tenantID']),

      namaTipeAset: json['namaTipeAset'] ?? 'Tanpa Nama',
      deskripsi: json['deskripsi'],
      listTarif: parsedTarif,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) '_id': id,
      'tenantID': tenantID,
      'namaTipeAset': namaTipeAset,
      'deskripsi': deskripsi,
      // Saat kirim balik ke server, biasanya listTarif tidak perlu dikirim (read-only)
      // tapi jika perlu, bisa di-uncomment:
      // 'listTarif': listTarif.map((e) => e.toJson()).toList(),
    };
  }
}