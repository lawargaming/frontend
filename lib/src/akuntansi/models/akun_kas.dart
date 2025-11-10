import 'dart:math';
import 'package:json_annotation/json_annotation.dart';

part 'akun_kas.g.dart'; // Tambahkan ini

@JsonSerializable() // Tambahkan ini
class AkunKas {
  @JsonKey(name: '_id') // Tambahkan ini
  String? id;

  final String akunKasID;
  String namaAkun;
  double saldo;
  String tipeAkun;
  String status;
  String? nomorAkun;
  String? keterangan;
  final String? tenantID;

  AkunKas({
    this.id,
    required this.akunKasID,
    required this.namaAkun,
    required this.saldo,
    required this.tipeAkun,
    required this.status,
    this.nomorAkun,
    this.keterangan,
    this.tenantID, // Tambahkan di konstruktor

  });

  // --- UBAH INI ---
  factory AkunKas.fromJson(Map<String, dynamic> json) => _$AkunKasFromJson(json);
  Map<String, dynamic> toJson() => _$AkunKasToJson(this);
// --- AKHIR PERUBAHAN ---
}

// Fungsi helper (tetap sama)
String generateAkunKasID() {
  final random = Random();
  final number = random.nextInt(999).toString().padLeft(3, '0');
  return 'AK$number';
}