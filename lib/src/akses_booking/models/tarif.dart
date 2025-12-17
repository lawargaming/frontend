class Tarif {
  final String? id;
  final String tenantID;
  final String namaTarif;
  final double harga;
  final String basisPerhitungan; // "per jam" atau "per sesi"
  final int durasiMinimum; // dalam menit

  // Rules Engine Fields
  final String jamMulai;
  final String jamSelesai;
  final List<int> hariAktif; // 0=Minggu, 1=Senin...
  final int prioritas;
  final bool isDefault;

  // List ID Tipe Aset yang terkait
  final List<String> tipeAsetID;

  // Field Virtual (Untuk UI List - tidak dikirim ke backend)
  final String? namaTipeAset;

  Tarif({
    this.id,
    required this.tenantID,
    required this.namaTarif,
    required this.harga,
    required this.basisPerhitungan,
    required this.durasiMinimum,
    this.jamMulai = "00:00",
    this.jamSelesai = "23:59",
    this.hariAktif = const [],
    this.prioritas = 1,
    this.isDefault = false,
    this.tipeAsetID = const [],
    this.namaTipeAset,
  });

  // --- MANUAL FACTORY YANG AMAN (ROBUST) ---
  factory Tarif.fromJson(Map<String, dynamic> json) {

    // 1. Helper: Parsing ID (bisa string "123" atau object {"_id": "123"})
    String parseId(dynamic val) {
      if (val is String) return val;
      if (val is Map && val['_id'] != null) return val['_id'].toString();
      return '';
    }

    // 2. Helper: Parsing List ID Tipe Aset
    List<String> parseListIds(dynamic val) {
      if (val == null) return [];
      if (val is List) {
        return val.map((e) => parseId(e)).where((id) => id.isNotEmpty).toList();
      }
      return [];
    }

    // 3. Helper: Parsing Hari Aktif
    List<int> parseHari(dynamic val) {
      if (val is List) {
        return val.map((e) => int.tryParse(e.toString()) ?? 0).toList();
      }
      return [];
    }

    // 4. Logic Ekstrak Nama Tipe Aset (dari Populate)
    String? extractedNama;
    if (json['tipeAsetID'] is List && (json['tipeAsetID'] as List).isNotEmpty) {
      final first = (json['tipeAsetID'] as List).first;
      if (first is Map && first.containsKey('namaTipeAset')) {
        extractedNama = first['namaTipeAset'];
      }
    }

    // 5. KONSTRUKSI OBJECT (Dengan Default Value agar tidak Crash)
    return Tarif(
      id: json['_id'] ?? json['id'],
      tenantID: parseId(json['tenantID']),
      namaTarif: json['namaTarif'] ?? 'Tanpa Nama', // Default jika null

      // Parse Angka dengan aman
      harga: double.tryParse(json['harga'].toString()) ?? 0.0,
      durasiMinimum: int.tryParse(json['durasiMinimum'].toString()) ?? 60,

      // [PENTING] Berikan default value untuk String yang sering null
      basisPerhitungan: json['basisPerhitungan'] ?? 'per jam',
      jamMulai: json['jamMulai'] ?? '00:00',
      jamSelesai: json['jamSelesai'] ?? '23:59',

      hariAktif: parseHari(json['hariAktif']),
      prioritas: int.tryParse(json['prioritas'].toString()) ?? 1,
      isDefault: json['isDefault'] == true,

      tipeAsetID: parseListIds(json['tipeAsetID']),
      namaTipeAset: extractedNama,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) '_id': id,
      'tenantID': tenantID,
      'namaTarif': namaTarif,
      'harga': harga,
      'basisPerhitungan': basisPerhitungan,
      'durasiMinimum': durasiMinimum,
      'jamMulai': jamMulai,
      'jamSelesai': jamSelesai,
      'hariAktif': hariAktif,
      'prioritas': prioritas,
      'isDefault': isDefault,
      'tipeAsetID': tipeAsetID,
      // namaTipeAset tidak dikirim ke backend
    };
  }
}