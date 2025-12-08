import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';

class PelangganService extends BaseApiService {
  static const String _path = "/api/pelanggan";

  Future<List<Pelanggan>> getAllPelanggan(String tenantID) async {
    try {
      final response = await dio.get(_path, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => Pelanggan.fromJson(json)).toList();
    } on DioException catch (e) {
      // --- PERBAIKAN: Handle 404 secara eksplisit ---
      if (e.response?.statusCode == 404) {
        // Jika 404 (Tidak ada data), kembalikan list kosong agar UI tidak error
        return [];
      }
      Log.e('PelangganService', 'getAllPelanggan Error', error: e);
      throw ServerException('Gagal memuat pelanggan: ${e.message}');
    } catch (e) {
      Log.e('PelangganService', 'getAllPelanggan Error', error: e);
      throw ServerException('Gagal memuat pelanggan');
    }
  }

  Future<Pelanggan> createPelanggan(Pelanggan data) async {
    try {
      final response = await dio.post(_path, data: data.toJson());
      // Handle response structure { message: "...", data: { ... } }
      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return Pelanggan.fromJson(body['data']);
      }
      return Pelanggan.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      throw ServerException(e.response?.data['message'] ?? 'Gagal membuat pelanggan');
    }
  }

  Future<Pelanggan> updatePelanggan(Pelanggan data) async {
    if (data.id == null) throw Exception("ID Pelanggan null");
    try {
      final response = await dio.put('$_path/${data.id}', data: data.toJson());
      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return Pelanggan.fromJson(body['data']);
      }
      return Pelanggan.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update pelanggan');
    }
  }

  Future<void> deletePelanggan(String id) async {
    try {
      await dio.delete('$_path/$id');
    } catch (e) {
      throw ServerException('Gagal menghapus pelanggan');
    }
  }

  // Helper: Get Pelanggan By Id
  Future<Pelanggan?> getPelangganById(String id) async {
    try {
      final response = await dio.get('$_path/$id');
      return Pelanggan.fromJson(unwrapData(response.data));
    } catch (e) {
      return null;
    }
  }
}