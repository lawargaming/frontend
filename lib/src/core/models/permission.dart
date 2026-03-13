// Manual fromJson/toJson - no .g.dart needed

class Permission {
  final String id;
  final String nama;
  final String grup;
  final String? deskripsi;

  Permission({
    required this.id,
    required this.nama,
    required this.grup,
    this.deskripsi,
  });

  factory Permission.fromJson(Map<String, dynamic> json) => Permission(
        id: json['_id'] as String? ?? '',
        nama: json['nama'] as String? ?? '',
        grup: json['grup'] as String? ?? '',
        deskripsi: json['deskripsi'] as String?,
      );

  Map<String, dynamic> toJson() => {
        '_id': id,
        'nama': nama,
        'grup': grup,
        if (deskripsi != null) 'deskripsi': deskripsi,
      };
}