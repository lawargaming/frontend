// Manual fromJson/toJson - no .g.dart needed

class ItemPembelian {
  final String? bahanBakuID;
  final int jumlahStok;
  final String satuan;
  final double hargaBeli;

  ItemPembelian({
    this.bahanBakuID,
    required this.jumlahStok,
    required this.satuan,
    required this.hargaBeli,
  });

  factory ItemPembelian.fromJson(Map<String, dynamic> json) {
    return ItemPembelian(
      bahanBakuID: json['bahanBakuID'] as String?,
      jumlahStok: (json['jumlahStok'] as num?)?.toInt() ?? 0,
      satuan: json['satuan'] as String? ?? '',
      hargaBeli: (json['hargaBeli'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'jumlahStok': jumlahStok,
    'satuan': satuan,
    'hargaBeli': hargaBeli,
    if (bahanBakuID != null) 'bahanBakuID': bahanBakuID,
  };
}

class Pembelian {
  String? id;
  final String tanggal;
  final String? akunKasID;
  final double totalBiaya;
  final String supplier;
  final String? keterangan;
  final List<ItemPembelian> items;
  final String? tenantID;
  final String? penggunaID;
  final String? nomorFaktur;

  Pembelian({
    this.id,
    required this.tanggal,
    this.akunKasID,
    required this.totalBiaya,
    required this.supplier,
    this.keterangan,
    required this.items,
    this.tenantID,
    this.penggunaID,
    this.nomorFaktur,
  });

  factory Pembelian.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<ItemPembelian> items = [];
    if (rawItems is List) {
      items = rawItems.map((e) => ItemPembelian.fromJson(e as Map<String, dynamic>)).toList();
    }

    return Pembelian(
      id: json['_id'] as String?,
      tanggal: json['tanggal'] as String? ?? '',
      akunKasID: json['akunKasID'] as String?,
      totalBiaya: (json['totalBiaya'] as num?)?.toDouble() ?? 0,
      supplier: json['supplier'] as String? ?? '',
      keterangan: json['keterangan'] as String?,
      items: items,
      tenantID: json['tenantID'] as String?,
      penggunaID: json['dicatatOleh'] as String?,
      nomorFaktur: json['nomorFaktur'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'tanggal': tanggal,
      'totalBiaya': totalBiaya,
      'supplier': supplier,
      'items': items.map((e) => e.toJson()).toList(),
    };
    if (id != null) data['_id'] = id;
    if (akunKasID != null) data['akunKasID'] = akunKasID;
    if (keterangan != null) data['keterangan'] = keterangan;
    if (tenantID != null) data['tenantID'] = tenantID;
    if (penggunaID != null) data['dicatatOleh'] = penggunaID;
    if (nomorFaktur != null) data['nomorFaktur'] = nomorFaktur;
    return data;
  }
}