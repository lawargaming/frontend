import 'dart:io';
import 'package:dio/dio.dart'; // Import Dio
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart'; // Custom Exception

// Models
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';

class InventoryService extends BaseApiService {

  static const String _pathKategori = "/api/kategori";
  static const String _pathProduk = "/api/produk";
  static const String _pathBahanBaku = "/api/bahanbaku";

  // ===========================================================================
  // MODULE: KATEGORI
  // ===========================================================================

  Future<List<Kategori>> getKategori(String tenantID) async {
    try {
      // Dio.get otomatis return decoded data (Map/List), bukan String
      final response = await dio.get(
          _pathKategori,
          queryParameters: {'tenantID': tenantID}
      );

      final List rawList = unwrapData(response.data);
      return rawList.map((json) => Kategori.fromJson(json)).toList();

    } on DioException catch (e) {
      // DioException membungkus response error dari server
      final msg = e.response?.data['message'] ?? e.message;
      throw ServerException('Gagal memuat kategori: $msg');
    } catch (e) {
      throw ServerException('Error tidak dikenal: $e');
    }
  }

  Future<Kategori> createKategori(Kategori kategori) async {
    try {
      // Dio otomatis jsonEncode body
      final response = await dio.post(_pathKategori, data: kategori.toJson());
      return Kategori.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal membuat kategori';
      throw ServerException(msg);
    }
  }

  Future<Kategori> updateKategori(Kategori kategori) async {
    try {
      final response = await dio.put(
          '$_pathKategori/${kategori.id}',
          data: kategori.toJson()
      );
      return Kategori.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update kategori');
    }
  }

  Future<void> deleteKategori(String id) async {
    try {
      await dio.delete('$_pathKategori/$id');
    } catch (e) {
      throw ServerException('Gagal hapus kategori');
    }
  }

  // ===========================================================================
  // MODULE: PRODUK
  // ===========================================================================

  Future<List<Produk>> getProduk(String tenantID) async {
    try {
      print("📡 [InventoryService] Requesting Produk for Tenant: $tenantID"); // DEBUG REQUEST

      final response = await dio.get(_pathProduk, queryParameters: {'tenantID': tenantID});
      print("✅ [InventoryService] Produk Response Code: ${response.statusCode}"); // DEBUG STATUS

      final List rawList = unwrapData(response.data);
      print("📦 [InventoryService] Total Produk Fetched: ${rawList.length}"); // DEBUG JUMLAH DATA

      return rawList.map((json) => Produk.fromJson(json)).toList();
    } catch (e) {
      print("🛑 [InventoryService] Error getProduk: $e"); // DEBUG ERROR
      Log.e('InventoryService', 'getProduk Error', error: e);
      throw ServerException('Gagal memuat produk');
    }
  }

  Future<Produk> createProduk(Produk produk) async {
    try {
      final response = await dio.post(_pathProduk, data: produk.toJson());
      return Produk.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      throw ServerException(e.response?.data['message'] ?? 'Gagal create produk');
    }
  }

  // --- DIO MULTIPART UPLOAD (JAUH LEBIH BERSIH) ---
  Future<Produk> createProdukWithImage(Produk produk, File? imageFile) async {
    Log.i('InventoryService', '📸 Uploading Produk (Dio Multipart): ${produk.namaProduk}');

    try {
      // 1. Convert Object to Map
      final Map<String, dynamic> mapData = produk.toJson();

      // Bersihkan field null/list agar FormData tidak error (Dio FormData butuh String/MultipartFile)
      mapData.removeWhere((key, value) => value == null);

      // Handling Nested Object (Resep) untuk FormData
      // FormData Dio tidak bisa langsung kirim List<Object>, harus di-encode string dulu jika backend multer biasa
      if (produk.resep.isNotEmpty) {
        // Hapus list asli, ganti dengan string JSON
        mapData.remove('resep');
        mapData['resep'] = produk.resep.map((e) => e.toJson()).toList(); // Dio biasanya pintar, tapi jika backend error, gunakan jsonEncode
      }

      // 2. Attach File
      if (imageFile != null) {
        String fileName = imageFile.path.split('/').last;
        mapData['gambarProduk'] = await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
        );
      }

      // 3. Buat FormData
      final formData = FormData.fromMap(mapData);

      // 4. Kirim!
      final response = await dio.post(
        _pathProduk,
        data: formData,
        // onSendProgress: (count, total) => print('Upload: $count/$total'), // Bisa tambah progress bar nanti
      );

      return Produk.fromJson(unwrapData(response.data));

    } on DioException catch (e) {
      Log.e('Inventory', 'Upload Gagal', error: e);
      throw ServerException(e.response?.data['message'] ?? 'Gagal upload produk');
    }
  }

  Future<Produk> updateProduk(Produk produk) async {
    try {
      final response = await dio.put('$_pathProduk/${produk.id}', data: produk.toJson());
      return Produk.fromJson(unwrapData(response.data));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteProduk(String id) async {
    await dio.delete('$_pathProduk/$id');
  }

  // ===========================================================================
  // MODULE: BAHAN BAKU
  // ===========================================================================

  Future<List<BahanBaku>> getBahanBaku(String tenantID) async {
    try {

      final response = await dio.get(_pathBahanBaku, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      return raw.map((e) => BahanBaku.fromJson(e)).toList();
    } catch (e) {
      throw ServerException('Gagal memuat bahan baku');
    }
  }

  Future<BahanBaku> createBahanBaku(BahanBaku bahan) async {
    try {
      final response = await dio.post(_pathBahanBaku, data: bahan.toJson());
      return BahanBaku.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal buat bahan baku');
    }
  }

  Future<BahanBaku> updateBahanBaku(BahanBaku bahan) async {
    try {
      final response = await dio.put('$_pathBahanBaku/${bahan.id}', data: bahan.toJson());
      return BahanBaku.fromJson(unwrapData(response.data));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteBahanBaku(String id) async {
    await dio.delete('$_pathBahanBaku/$id');
  }
}