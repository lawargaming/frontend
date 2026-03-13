// [FILE: lib/src/inventori/screens/kelola_pajak_produk_dialog.dart]
// Dialog untuk assign/unassign pajak ke produk
// Responsive: works on small phones to large tablets

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/src/pajak/models/pajak.dart';
import 'package:produk_coba_coba/src/pajak/models/produk_pajak.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/services/pajak_service.dart';
import '../../shared/widgets/app_overlay_dialog.dart';

class KelolaPajakProdukDialog extends StatefulWidget {
  final Produk produk;
  final String tenantID;

  const KelolaPajakProdukDialog({
    super.key,
    required this.produk,
    required this.tenantID,
  });

  @override
  State<KelolaPajakProdukDialog> createState() => _KelolaPajakProdukDialogState();
}

class _KelolaPajakProdukDialogState extends State<KelolaPajakProdukDialog> {
  final PajakService _pajakService = PajakService();

  bool _isLoading = true;
  List<ProdukPajak> _assignedPajak = [];
  List<Pajak> _allPajak = [];
  String? _error;
  bool _isAssigning = false;

  @override
  void initState() {
    super.initState();
    Log.d('KelolaPajak', '╔═══════════════════════════════════════════╗');
    Log.d('KelolaPajak', '║ KELOLA PAJAK PRODUK DIALOG OPENED         ║');
    Log.d('KelolaPajak', '╚═══════════════════════════════════════════╝');
    Log.d('KelolaPajak', '📦 Produk: ${widget.produk.namaProduk}');
    Log.d('KelolaPajak', '📦 ProdukID: ${widget.produk.id}');
    Log.d('KelolaPajak', '📦 TenantID: ${widget.tenantID}');
    _loadData();
  }

  Future<void> _loadData() async {
    Log.d('KelolaPajak._loadData', '═══════════════════════════════════════');
    Log.d('KelolaPajak._loadData', '🔄 Memuat data pajak untuk: ${widget.produk.namaProduk}');
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        _pajakService.getPajakByProduk(widget.produk.id!),
        _pajakService.getAll(widget.tenantID),
      ]);

      final assigned = results[0] as List<ProdukPajak>;
      final allPajak = results[1] as List<Pajak>;
      // Only show "Per Produk" taxes since "Per Transaksi" auto-applies
      final perProdukOnly = allPajak.where((p) => p.tipePajak == true && p.statusPajak).toList();

      Log.d('KelolaPajak._loadData', '📊 Total pajak tenant: ${allPajak.length}');
      for (final p in allPajak) {
        final status = p.statusPajak ? '✅ Aktif' : '❌ Non-Aktif';
        final included = p.tipePajak == true && p.statusPajak ? '✅ SHOWN' : '⏭️ HIDDEN';
        Log.d('KelolaPajak._loadData', '  📋 ${p.namaPajak} | ${p.tipePajak} | ${p.tarifLabel} | ${p.modelLabel} | $status → $included');
      }
      Log.d('KelolaPajak._loadData', '📊 Tersedia (Per Produk & Aktif): ${perProdukOnly.length}');
      Log.d('KelolaPajak._loadData', '🔗 Sudah terpasang di produk ini: ${assigned.length}');
      for (final pp in assigned) {
        Log.d('KelolaPajak._loadData', '  ✅ ${pp.namaPajak} (relasiID: ${pp.id}, pajakID: ${pp.pajakID})');
      }
      Log.d('KelolaPajak._loadData', '═══════════════════════════════════════');

      if (mounted) {
        setState(() {
          _assignedPajak = assigned;
          _allPajak = perProdukOnly;
          _isLoading = false;
        });
      }
    } catch (e) {
      Log.e('KelolaPajak._loadData', '❌ Error loading data: $e');
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  Future<void> _assignPajak(Pajak pajak) async {
    if (_isAssigning || pajak.id == null || widget.produk.id == null) return;
    setState(() => _isAssigning = true);
    HapticFeedback.mediumImpact();

    Log.d('KelolaPajak._assignPajak', '╔═══════════════════════════════════════════╗');
    Log.d('KelolaPajak._assignPajak', '║ ASSIGNING PAJAK KE PRODUK                ║');
    Log.d('KelolaPajak._assignPajak', '╚═══════════════════════════════════════════╝');
    Log.d('KelolaPajak._assignPajak', '📦 Produk: ${widget.produk.namaProduk} (${widget.produk.id})');
    Log.d('KelolaPajak._assignPajak', '📋 Pajak: ${pajak.namaPajak} (${pajak.id})');
    Log.d('KelolaPajak._assignPajak', '📋 Tarif: ${pajak.tarifLabel} | Model: ${pajak.modelLabel} | Tipe: ${pajak.tipePajak}');
    Log.d('KelolaPajak._assignPajak', '📋 Prioritas: ${pajak.prioritas}');
    Log.d('KelolaPajak._assignPajak', '🚀 Mengirim POST /api/produkpajak ...');

    try {
      await _pajakService.assignPajak(produkID: widget.produk.id!, pajakID: pajak.id!);
      Log.s('KelolaPajak._assignPajak', '✅ BERHASIL! ${pajak.namaPajak} (${pajak.tarifLabel}) → ${widget.produk.namaProduk}');
      Log.d('KelolaPajak._assignPajak', '🔄 Reload data...');
      await _loadData();
    } catch (e) {
      Log.e('KelolaPajak._assignPajak', '❌ GAGAL assign: $e');
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: 'Gagal Assign Pajak',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isAssigning = false);
    }
  }

  Future<void> _unassignPajak(ProdukPajak pp) async {
    if (_isAssigning || pp.id == null) return;
    setState(() => _isAssigning = true);
    HapticFeedback.mediumImpact();

    Log.d('KelolaPajak._unassignPajak', '╔═══════════════════════════════════════════╗');
    Log.d('KelolaPajak._unassignPajak', '║ UNASSIGNING PAJAK DARI PRODUK            ║');
    Log.d('KelolaPajak._unassignPajak', '╚═══════════════════════════════════════════╝');
    Log.d('KelolaPajak._unassignPajak', '📦 Produk: ${widget.produk.namaProduk} (${widget.produk.id})');
    Log.d('KelolaPajak._unassignPajak', '📋 Pajak: ${pp.namaPajak} (relasiID: ${pp.id})');
    Log.d('KelolaPajak._unassignPajak', '🗑️ Mengirim DELETE /api/produkpajak/${pp.id} ...');

    try {
      await _pajakService.unassignPajak(pp.id!);
      Log.s('KelolaPajak._unassignPajak', '✅ BERHASIL! ${pp.namaPajak} dilepas dari ${widget.produk.namaProduk}');
      Log.d('KelolaPajak._unassignPajak', '🔄 Reload data...');
      await _loadData();
    } catch (e) {
      Log.e('KelolaPajak._unassignPajak', '❌ GAGAL unassign: $e');
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: 'Gagal Lepas Pajak',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isAssigning = false);
    }
  }

  /// Pajak IDs yang sudah di-assign ke produk ini
  Set<String> get _assignedIds => _assignedPajak.map((pp) => pp.pajakID).toSet();

  /// Pajak yang belum di-assign
  List<Pajak> get _availablePajak => _allPajak.where((p) => p.id != null && !_assignedIds.contains(p.id)).toList();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isSmall = mq.size.width < 400;
    final maxH = mq.size.height * 0.75;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: isSmall ? 12 : 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 480, maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            if (_isLoading)
              const Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())
            else if (_error != null)
              _buildError()
            else
              Flexible(child: _buildContent()),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ───
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF4361EE), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kelola Pajak Produk', style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text(
                  widget.produk.namaProduk,
                  style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600]),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 22),
            onPressed: () => Navigator.pop(context),
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey[100],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  // ─── CONTENT ───
  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Assigned Section ──
          Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded, size: 18, color: Color(0xFF4CAF50)),
              const SizedBox(width: 8),
              Text(
                'Pajak Terpasang (${_assignedPajak.length})',
                style: AppTextStyles.w600_13.copyWith(color: const Color(0xFF333333)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_assignedPajak.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFE082)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFFF9A825), size: 28),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada pajak terpasang',
                    style: AppTextStyles.bodySmall.copyWith(color: const Color(0xFFF57F17), fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pilih pajak dari daftar di bawah',
                    style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600], fontSize: 11),
                  ),
                ],
              ),
            )
          else
            ...List.generate(_assignedPajak.length, (i) {
              final pp = _assignedPajak[i];
              // Find full pajak info from _allPajak
              final full = _allPajak.where((p) => p.id == pp.pajakID).firstOrNull;
              return _buildAssignedTile(pp, full, i);
            }),

          const SizedBox(height: 24),

          // ── Available Section ──
          Row(
            children: [
              const Icon(Icons.add_circle_outline_rounded, size: 18, color: Color(0xFF4361EE)),
              const SizedBox(width: 8),
              Text(
                'Pajak Tersedia (${_availablePajak.length})',
                style: AppTextStyles.w600_13.copyWith(color: const Color(0xFF333333)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_availablePajak.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Text(
                _allPajak.isEmpty
                    ? 'Tidak ada pajak "Per Produk" yang aktif'
                    : 'Semua pajak sudah terpasang',
                style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            )
          else
            ...List.generate(_availablePajak.length, (i) {
              final pajak = _availablePajak[i];
              return _buildAvailableTile(pajak, i);
            }),
        ],
      ),
    );
  }

  // ─── ASSIGNED TILE ───
  Widget _buildAssignedTile(ProdukPajak pp, Pajak? full, int index) {
    final tarif = full?.tarifLabel ?? '';
    final model = full?.modelLabel ?? '';

    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 0 : 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8E6C9)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.check_rounded, color: Color(0xFF4CAF50), size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pp.namaPajak, style: AppTextStyles.w600_13.copyWith(color: const Color(0xFF1B5E20))),
                if (tarif.isNotEmpty)
                  Text('$tarif • $model', style: AppTextStyles.bodySmall.copyWith(color: const Color(0xFF388E3C), fontSize: 11)),
              ],
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _isAssigning ? null : () => _unassignPajak(pp),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Icon(Icons.close_rounded, color: Colors.red[600], size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── AVAILABLE TILE ───
  Widget _buildAvailableTile(Pajak pajak, int index) {
    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 0 : 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _isAssigning ? null : () => _assignPajak(pajak),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.add_rounded, color: Color(0xFF4361EE), size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pajak.namaPajak, style: AppTextStyles.w600_13),
                      Text(
                        '${pajak.tarifLabel} • ${pajak.modelLabel} • Prioritas ${pajak.prioritas}',
                        style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[500], fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (_isAssigning)
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Icon(Icons.chevron_right_rounded, color: Colors.grey[400], size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── ERROR ───
  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 40),
          const SizedBox(height: 12),
          Text('Gagal memuat data', style: AppTextStyles.w600_13.copyWith(color: Colors.red[400])),
          const SizedBox(height: 8),
          TextButton.icon(onPressed: _loadData, icon: const Icon(Icons.refresh, size: 16), label: const Text('Coba Lagi')),
        ],
      ),
    );
  }

  // ─── FOOTER ───
  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 14, color: Colors.grey[400]),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Hanya pajak "Per Produk" yang ditampilkan. Pajak "Per Transaksi" otomatis berlaku.',
              style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[500], fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}
