import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';

// Models
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';

class InventoryService extends BaseApiService {

  static const String _pathKategori = "/api/kategori";
  static const String _pathProduk = "/api/produk";
  static const String _pathBahanBaku = "/api/bahanbaku";

  // --- IN-MEMORY CACHE ---
  List<Kategori>? _cachedKategori;
  List<Produk>? _cachedProduk;
  List<BahanBaku>? _cachedBahanBaku;

  // --- ISOLATE PARSING HELPERS ---
  static List<Kategori> _parseKategoriList(List raw) => raw.map((json) => Kategori.fromJson(json)).toList();
  static List<Produk> _parseProdukList(List raw) => raw.map((json) => Produk.fromJson(json)).toList();
  static List<BahanBaku> _parseBahanBakuList(List raw) => raw.map((json) => BahanBaku.fromJson(json)).toList();

  // ===========================================================================
  // MODULE: KATEGORI
  // ===========================================================================

  Future<List<Kategori>> getKategori(String tenantID, {bool forceRefresh = false}) async {
    if (forceRefresh) _cachedKategori = null;
    
    // 1. Cek Cache (0 ms)
    if (_cachedKategori != null) return _cachedKategori!;

    try {
      final response = await dio.get(_pathKategori, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);

      // 2. Parsing Background
      _cachedKategori = await compute(_parseKategoriList, rawList);
      return _cachedKategori!;
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? e.message;
      throw ServerException('Gagal memuat kategori: $msg');
    } catch (e) {
      throw ServerException('Error tidak dikenal: $e');
    }
  }

  Future<Kategori> createKategori(Kategori kategori) async {
    try {
      final response = await dio.post(_pathKategori, data: kategori.toJson());
      _cachedKategori = null; // Invalidate cache
      return Kategori.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal membuat kategori';
      throw ServerException(msg);
    }
  }

  Future<Kategori> updateKategori(Kategori kategori) async {
    try {
      final response = await dio.put('$_pathKategori/${kategori.id}', data: kategori.toJson());
      _cachedKategori = null; // Invalidate cache
      return Kategori.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update kategori');
    }
  }

  Future<void> deleteKategori(String id) async {
    try {
      await dio.delete('$_pathKategori/$id');
      _cachedKategori = null; // Invalidate cache
    } catch (e) {
      throw ServerException('Gagal hapus kategori');
    }
  }

  // ===========================================================================
  // MODULE: PRODUK
  // ===========================================================================

  Future<List<Produk>> getProduk(String tenantID, {bool forceRefresh = false}) async {
    if (forceRefresh) _cachedProduk = null;
    
    if (_cachedProduk != null) return _cachedProduk!;

    try {
      Log.i('InventoryService', "📡 Requesting Produk for Tenant: $tenantID");

      final response = await dio.get(_pathProduk, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);

      _cachedProduk = await compute(_parseProdukList, rawList);
      Log.i('InventoryService', "📦 Total Produk Fetched & Cached: ${_cachedProduk!.length}");

      return _cachedProduk!;
    } catch (e) {
      Log.e('InventoryService', 'getProduk Error', error: e);
      throw ServerException('Gagal memuat produk');
    }
  }

  Future<Produk> createProduk(Produk produk) async {
    try {
      final response = await dio.post(_pathProduk, data: produk.toJson());
      _cachedProduk = null; // Invalidate cache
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
      );

      _cachedProduk = null; // Invalidate cache
      return Produk.fromJson(unwrapData(response.data));

    } on DioException catch (e) {
      Log.e('Inventory', 'Upload Gagal', error: e);
      throw ServerException(e.response?.data['message'] ?? 'Gagal upload produk');
    }
  }

  Future<Produk> updateProduk(Produk produk) async {
    try {
      final response = await dio.put('$_pathProduk/${produk.id}', data: produk.toJson());
      _cachedProduk = null; // Invalidate cache
      return Produk.fromJson(unwrapData(response.data));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteProduk(String id) async {
    await dio.delete('$_pathProduk/$id');
    _cachedProduk = null; // Invalidate cache
  }

  // ===========================================================================
  // MODULE: BAHAN BAKU
  // ===========================================================================

  Future<List<BahanBaku>> getBahanBaku(String tenantID, {bool forceRefresh = false}) async {
    if (forceRefresh) _cachedBahanBaku = null;
    
    if (_cachedBahanBaku != null) return _cachedBahanBaku!;

    try {
      final response = await dio.get(_pathBahanBaku, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      _cachedBahanBaku = await compute(_parseBahanBakuList, raw);
      return _cachedBahanBaku!;
    } catch (e) {
      throw ServerException('Gagal memuat bahan baku');
    }
  }

  Future<BahanBaku> createBahanBaku(BahanBaku bahan) async {
    try {
      final response = await dio.post(_pathBahanBaku, data: bahan.toJson());
      _cachedBahanBaku = null; // Invalidate cache
      return BahanBaku.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal buat bahan baku');
    }
  }

  Future<BahanBaku> updateBahanBaku(BahanBaku bahan) async {
    try {
      final response = await dio.put('$_pathBahanBaku/${bahan.id}', data: bahan.toJson());
      _cachedBahanBaku = null; // Invalidate cache
      return BahanBaku.fromJson(unwrapData(response.data));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteBahanBaku(String id) async {
    await dio.delete('$_pathBahanBaku/$id');
    _cachedBahanBaku = null; // Invalidate cache
  }
}