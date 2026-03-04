import 'package:json_annotation/json_annotation.dart';

part 'tenant.g.dart';

@JsonSerializable()
class Tenant {
  @JsonKey(name: '_id')
  final String id;

  final String namaToko;

  @JsonKey(defaultValue: 'aktif')
  final String status;

  final String? alamat;
  final String? kota;
  final String? kodePos;
  final String? nomorTelepon;
  final String? emailBisnis;
  final String? logoUrl;
  final String? footerStruk; // Teks footer di struk belanja
  final String? idNPWP;

  @JsonKey(defaultValue: 0)
  final double persenPajak;

  @JsonKey(defaultValue: 'Sudah Termasuk (Inclusive)')
  final String tipePajak;

  @JsonKey(defaultValue: false)
  final bool isSetupComplete;

  Tenant({
    required this.id,
    required this.namaToko,
    this.status = 'aktif',
    this.alamat,
    this.kota,
    this.kodePos,
    this.nomorTelepon,
    this.emailBisnis,
    this.logoUrl,
    this.footerStruk,
    this.idNPWP,
    this.persenPajak = 0,
    this.tipePajak = 'Sudah Termasuk (Inclusive)',
    this.isSetupComplete = false,
  });

  factory Tenant.fromJson(Map<String, dynamic> json) => _$TenantFromJson(json);
  Map<String, dynamic> toJson() => _$TenantToJson(this);
}