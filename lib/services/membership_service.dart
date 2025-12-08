import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/paket_membership.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/membership.dart';

class MembershipService extends BaseApiService {
  static const String _pathPaket = "/api/paketmembership";
  static const String _pathMembership = "/api/membership";

  // --- HELPER ERROR ---
  String _parseError(Object e, String defaultMessage) {
    if (e is DioException) {
      if (e.response?.data != null) {
        final data = e.response?.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) return data['message'];
        if (data is String) return data.length > 100 ? "$defaultMessage (Server Error)" : data;
      }
      if (e.type == DioExceptionType.connectionTimeout) return "Koneksi Timeout";
      return "$defaultMessage. (${e.response?.statusCode})";
    }
    return "$defaultMessage: $e";
  }

  // ===========================================================================
  // MODULE: PAKET MEMBERSHIP
  // ===========================================================================

  Future<List<PaketMembership>> getAllPaketMembership(String tenantID) async {
    try {
      final response = await dio.get(_pathPaket, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => PaketMembership.fromJson(json)).toList();
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) return [];
      throw ServerException(_parseError(e, 'Gagal memuat Paket Membership'));
    }
  }

  Future<PaketMembership> createPaketMembership(PaketMembership data) async {
    try {
      final response = await dio.post(_pathPaket, data: data.toJson());
      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return PaketMembership.fromJson(body['data']);
      }
      return PaketMembership.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException(_parseError(e, 'Gagal membuat Paket Membership'));
    }
  }

  Future<void> deletePaketMembership(String id) async {
    try {
      await dio.delete('$_pathPaket/$id');
    } catch (e) {
      throw ServerException(_parseError(e, 'Gagal menghapus Paket Membership'));
    }
  }

  // ===========================================================================
  // MODULE: MEMBERSHIP (User Subscription)
  // ===========================================================================

  Future<List<Membership>> getAllMembership(String tenantID) async {
    try {
      final response = await dio.get(_pathMembership, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => Membership.fromJson(json)).toList();
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) return [];
      throw ServerException(_parseError(e, 'Gagal memuat Data Membership'));
    }
  }

  Future<Membership> createMembership(Membership data) async {
    try {
      final response = await dio.post(_pathMembership, data: data.toJson());
      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return Membership.fromJson(body['data']);
      }
      return Membership.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException(_parseError(e, 'Gagal membuat Membership'));
    }
  }
}