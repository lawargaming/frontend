import 'package:flutter/material.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

import 'package:produk_coba_coba/src/keuangan/screens/keuangan_dashboard_screen.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/pembayaran_service.dart';
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';
import 'package:produk_coba_coba/src/akuntansi/models/metode_pembayaran.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/akun_kas_form_screen.dart';
// Note: We need flutter_secure_storage if using pengguna_id, but tenantID is provided.

// =============================================================================
// TAB 3: AKUN KAS & BANK — Dark cards with badge
// =============================================================================
class AkunKasBankTab extends StatefulWidget {
  final String tenantID;
  final String penggunaID;
  const AkunKasBankTab({super.key, required this.tenantID, required this.penggunaID});

  @override
  State<AkunKasBankTab> createState() => _AkunKasBankTabState();
}

class _AkunKasBankTabState extends State<AkunKasBankTab> {
  bool _isLoading = true;
  final AccountingService _accService = AccountingService();
  final PembayaranService _payService = PembayaranService();

  List<AkunKas> _akunKasList = [];
  List<MetodePembayaran> _metodeList = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _accService.getAkunKas(widget.tenantID),
        _payService.getMetodePembayaran(widget.tenantID),
      ]);
      if (mounted) {
        setState(() {
          _akunKasList = results[0] as List<AkunKas>;
          _metodeList = results[1] as List<MetodePembayaran>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showTransferDialog() {
    showDialog(
      context: context,
      builder: (context) => const _TransferDanaDialog(),
    );
  }

  void _showDeleteDialog({required String id, required String name, required bool isKas}) async {
    final confirmed = await AppOverlayDialog.showConfirm(
      context,
      title: 'Hapus ${isKas ? 'Akun Kas' : 'Metode Pembayaran'}',
      message: 'Apakah Anda yakin ingin menghapus $name?\nTindakan ini tidak dapat dibatalkan jika akun memiliki histori transaksi.',
      confirmText: 'Hapus',
      cancelText: 'Batal',
    );
    if (confirmed && mounted) {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      
      try {
        if (isKas) {
          await _accService.deleteAkunKas(id);
        } else {
          await _payService.deleteMetodePembayaran(id);
        }
        if (mounted) {
          Navigator.pop(context); // close loading
          _fetchData();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${isKas ? 'Akun Kas' : 'Metode Pembayaran'} $name berhasil dihapus'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // close loading
          final errMsg = e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', '').trim();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menghapus:\n$errMsg'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  void _showAddKas() async {
    // Navigate to AkunKasFormScreen
    final result = await Navigator.push<AkunKas>(
      context,
      MaterialPageRoute(
        builder: (_) => AkunKasFormScreen(
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );
    if (result != null) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      try {
        await _accService.createAkunKas(result);
        if (mounted) {
          Navigator.pop(context); // Close loading
          _fetchData();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Akun Kas berhasil dibuat')),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Close loading
          final errMsg = e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', '').trim();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal:\n$errMsg'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  void _showAddMetodeDialog() {
    final namaCtrl = TextEditingController();
    String kategori = 'tunai';
    AkunKas? selectedKas = _akunKasList.isNotEmpty ? _akunKasList.first : null;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                // Header
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFFF0ECFF), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.add_card_rounded, color: Colors.blueAccent, size: 20),
                  ),
                  const Gap(12),
                  Expanded(child: Text('Tambah Metode Bayar', style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black))),
                  IconButton(
                    onPressed: isSaving ? null : () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, size: 20, color: Colors.grey),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ]),

                const Gap(20),
                const Divider(height: 1, color: Colors.grey),
                const Gap(20),

                // Nama
                Text('Nama Metode *', style: AppTextStyles.w600_12.copyWith(color: Colors.black)),
                const Gap(8),
                TextField(
                  controller: namaCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: AppTextStyles.bodyLarge.copyWith(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: 'Contoh: BCA Transfer, Cash...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(color: Colors.grey),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.blueAccent, width: 2)),
                  ),
                ),

                const Gap(16),

                // Kategori
                Text('Jenis *', style: AppTextStyles.w600_12.copyWith(color: Colors.black)),
                const Gap(8),
                Row(children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setDlg(() => kategori = 'tunai'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: kategori == 'tunai' ? Colors.blueAccent.withOpacity(0.1) : Colors.transparent,
                          border: Border.all(color: kategori == 'tunai' ? Colors.blueAccent : Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.payments_rounded, size: 16, color: kategori == 'tunai' ? Colors.blueAccent : Colors.grey),
                          const Gap(6),
                          Text('Tunai', style: AppTextStyles.bodyMedium.copyWith(fontWeight: kategori == 'tunai' ? FontWeight.w600 : FontWeight.w400, color: kategori == 'tunai' ? Colors.blueAccent : Colors.grey)),
                        ]),
                      )
                    )
                  ),
                  const Gap(10),
                  Expanded(
                    child: InkWell(
                      onTap: () => setDlg(() => kategori = 'non-tunai'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: kategori == 'non-tunai' ? Colors.blueAccent.withOpacity(0.1) : Colors.transparent,
                          border: Border.all(color: kategori == 'non-tunai' ? Colors.blueAccent : Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.credit_card_rounded, size: 16, color: kategori == 'non-tunai' ? Colors.blueAccent : Colors.grey),
                          const Gap(6),
                          Text('Non-tunai', style: AppTextStyles.bodyMedium.copyWith(fontWeight: kategori == 'non-tunai' ? FontWeight.w600 : FontWeight.w400, color: kategori == 'non-tunai' ? Colors.blueAccent : Colors.grey)),
                        ]),
                      )
                    )
                  ),
                ]),

                const Gap(16),

                // Akun Kas Dropdown
                Text('Pilih Akun Kas *', style: AppTextStyles.w600_12.copyWith(color: Colors.black)),
                const Gap(8),
                if (_akunKasList.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.redAccent.withOpacity(0.4))),
                    child: Row(children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 18),
                      const Gap(8),
                      Expanded(child: Text('Akun Kas kosong. Harap buat Akun Kas terlebih dahulu.', style: AppTextStyles.bodySmall.copyWith(color: Colors.redAccent))),
                    ]),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(10)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<AkunKas>(
                        isExpanded: true,
                        value: selectedKas,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey),
                        style: AppTextStyles.bodyLarge.copyWith(color: Colors.black),
                        items: _akunKasList.map((k) => DropdownMenuItem(
                          value: k,
                          child: Text('${k.namaAkun} - ${k.tipeAkun}', overflow: TextOverflow.ellipsis),
                        )).toList(),
                        onChanged: (v) { if (v != null) setDlg(() => selectedKas = v); },
                      ),
                    ),
                  ),

                const Gap(24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : () async {
                      final nama = namaCtrl.text.trim();
                      if (nama.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama wajib diisi'), backgroundColor: Colors.redAccent));
                        return;
                      }
                      if (selectedKas == null || selectedKas!.id == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Akun Kas wajib dipilih'), backgroundColor: Colors.redAccent));
                        return;
                      }
                      
                      setDlg(() => isSaving = true);
                      try {
                        await _payService.createMetodePembayaran(
                          namaPembayaran: nama,
                          kategori: kategori,
                          tenantID: widget.tenantID,
                          akunKasID: selectedKas!.id!,
                        );
                        if (mounted) {
                          Navigator.pop(ctx);
                          _fetchData(); // Refresh UI
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Metode Pembayaran berhasil ditambahkan')));
                        }
                      } catch (e) {
                        setDlg(() => isSaving = false);
                        final errMsg = e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', '').trim();
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Gagal:\n$errMsg'), backgroundColor: Colors.redAccent),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: isSaving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text('Simpan', style: AppTextStyles.bold14),
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLargeScreen = MediaQuery.of(context).size.width >= 800;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- HEADER ---
          Row(
            children: [
              Expanded(
                child: Text(
                  "Daftar Akun Keuangan",
                  style: AppTextStyles.dmSansBold.copyWith(fontSize: 16.0, color: KeuanganColors.primaryBlack),
                ),
              ),
                OutlinedButton.icon(
                  onPressed: _showTransferDialog,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: Text(
                    "Pindah Dana",
                    style: AppTextStyles.dmSans12w600,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: KeuanganColors.primaryBlack,
                    side: BorderSide(color: Colors.grey.shade300),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              const Gap(8),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'kas') _showAddKas();
                  else if (val == 'metode') _showAddMetodeDialog();
                },
                offset: const Offset(0, 40),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'kas', 
                    child: Row(children: [const Icon(Icons.account_balance, size: 18), const Gap(10), Text('Tambah Akun Kas', style: AppTextStyles.dmSans14w500)])
                  ),
                  PopupMenuItem(
                    value: 'metode', 
                    child: Row(children: [const Icon(Icons.payment, size: 18), const Gap(10), Text('Tambah Metode Bayar', style: AppTextStyles.dmSans14w500)])
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: KeuanganColors.primaryBlack,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                      const Gap(6),
                      Text("Tambah Baru", style: AppTextStyles.dmSans12w600.copyWith(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const Gap(16),

          // --- CARDS GRID ---
          if (_isLoading)
            _buildSkeleton(isLargeScreen)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Akun Kas Utama", style: AppTextStyles.dmSansBold.copyWith(fontSize: 14, color: Colors.black87)),
                const Gap(10),
                if (_akunKasList.isEmpty)
                  const Padding(padding: EdgeInsets.all(16), child: Text("Belum ada Akun Kas"))
                else
                  _buildGrid(_akunKasList.map((k) => _AkunCard(
                    icon: k.tipeAkun.toLowerCase().contains('bank') ? Icons.account_balance_rounded : Icons.monetization_on_outlined,
                    badge: k.tipeAkun,
                    badgeColor: KeuanganColors.accentGreen,
                    name: k.namaAkun,
                    subtitle: k.nomorAkun ?? "-",
                    saldo: "Rp. ${k.saldo.toStringAsFixed(0)}",
                    onTap: () => _showDeleteDialog(
                      id: k.id ?? k.akunKasID,
                      name: k.namaAkun,
                      isKas: true,
                    ),
                  )).toList(), isLargeScreen),
                
                const Gap(24),
                Text("Metode Pembayaran", style: AppTextStyles.dmSansBold.copyWith(fontSize: 14, color: Colors.black87)),
                const Gap(10),
                if (_metodeList.isEmpty)
                  const Padding(padding: EdgeInsets.all(16), child: Text("Belum ada Metode Pembayaran"))
                else
                  _buildGrid(_metodeList.map((m) {
                    final isTunai = m.kategori.toLowerCase() == 'tunai';
                    final kasTerkait = _akunKasList.where((k) => k.id == m.akunKasID).firstOrNull;
                    return _AkunCard(
                      icon: m.isAutomated ? Icons.api_rounded : (isTunai ? Icons.payments_rounded : Icons.credit_card_rounded),
                      badge: m.kategori.toUpperCase(),
                      badgeColor: m.isAutomated ? const Color(0xFF9B59B6) : KeuanganColors.textGrey,
                      name: m.namaPembayaran,
                      subtitle: "Kas: ${kasTerkait?.namaAkun ?? '-'}", // Display associated Kas
                      saldo: "METODE AKTIF",
                      hideSaldoLabel: true,
                      onTap: () => _showDeleteDialog(
                        id: m.id!,
                        name: m.namaPembayaran,
                        isKas: false,
                      ),
                    );
                  }).toList(), isLargeScreen),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Widget> cards, bool isLargeScreen) {
    if (!isLargeScreen) {
      return Column(
        children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 12), child: c)).toList(),
      );
    }
    
    // Desktop: 2 items per row
    final rows = <Widget>[];
    for (int i = 0; i < cards.length; i += 2) {
      if (i + 1 < cards.length) {
        rows.add(Row(children: [ Expanded(child: cards[i]), const Gap(12), Expanded(child: cards[i+1]) ]));
      } else {
        rows.add(Row(children: [ Expanded(child: cards[i]), const Gap(12), Expanded(child: const SizedBox()) ]));
      }
      rows.add(const Gap(12));
    }
    return Column(children: rows);
  }

  Widget _buildSkeleton(bool isLargeScreen) {
    Widget skeletonCard() {
      return Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          height: 160,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
    }

    if (isLargeScreen) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: skeletonCard()),
              const Gap(12),
              Expanded(child: skeletonCard()),
            ],
          ),
          const Gap(12),
          Row(
            children: [
              Expanded(child: skeletonCard()),
              const Gap(12),
              Expanded(child: skeletonCard()),
            ],
          ),
        ],
      );
    } else {
      return Column(
        children: [
          skeletonCard(),
          const Gap(12),
          skeletonCard(),
          const Gap(12),
          skeletonCard(),
          const Gap(12),
          skeletonCard(),
        ],
      );
    }
  }
}

// =============================================================================
// AKUN CARD — Dark card matching mockup
// =============================================================================
class _AkunCard extends StatelessWidget {
  final IconData icon;
  final String badge;
  final Color badgeColor;
  final String name;
  final String subtitle;
  final String saldo;
  final bool hideSaldoLabel;
  final VoidCallback? onTap;

  const _AkunCard({
    required this.icon,
    required this.badge,
    required this.badgeColor,
    required this.name,
    required this.subtitle,
    required this.saldo,
    this.hideSaldoLabel = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D2D),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon + Badge row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: badgeColor, size: 22),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: AppTextStyles.dmSansW600.copyWith(fontSize: 11.0, color: badgeColor),
                  ),
                ),
              ],
            ),

            const Gap(16),

            // Name
            Text(
              name,
              style: AppTextStyles.dmSansBold.copyWith(fontSize: 16.0, color: Colors.white),
            ),
            const Gap(2),
            Text(
              subtitle,
              style: AppTextStyles.dmSans12w600.copyWith(color: Colors.white54, fontWeight: FontWeight.w400),
            ),

            const Gap(12),

            // Divider
            Divider(color: Colors.white.withOpacity(0.1), height: 1),

            const Gap(12),

            // Saldo
            if (!hideSaldoLabel)
              Text(
                "SALDO SAAT INI",
                style: AppTextStyles.dmSansBold.copyWith(fontSize: 10.0, color: Colors.white38,
                  letterSpacing: 1),
              ),
            if (!hideSaldoLabel) const Gap(4),
            Text(
              saldo,
              style: AppTextStyles.dmSansBold.copyWith(fontSize: 20.0, color: Colors.white,
                letterSpacing: -0.5),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// TRANSFER DANA DIALOG
// =============================================================================
class _TransferDanaDialog extends StatelessWidget {
  const _TransferDanaDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: 500, // Max width for desktop
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.swap_horiz_rounded, size: 24, color: KeuanganColors.primaryBlack),
                const Gap(12),
                Expanded(
                  child: Text(
                    "Transfer Dana Antar Akun",
                    style: AppTextStyles.dmSansBold.copyWith(fontSize: 18.0, color: KeuanganColors.primaryBlack),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: KeuanganColors.primaryBlack),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const Gap(16),
            const Divider(color: Color(0xFFEEEEEE), height: 1),
            const Gap(24),

            // Dropdowns row
            Row(
              children: [
                Expanded(
                  child: _buildFormField(
                    label: "Dari Akun",
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0), // Matching the grey background from mockup
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: 'Bank BCA (Utama)',
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          items: ['Bank BCA (Utama)', 'Kas Kecil (Laci)'].map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value, style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.w600, color: Colors.black54)),
                            );
                          }).toList(),
                          onChanged: (_) {},
                        ),
                      ),
                    ),
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: _buildFormField(
                    label: "Ke Akun",
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: 'Kas Kecil (Laci)',
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          items: ['Bank BCA (Utama)', 'Kas Kecil (Laci)'].map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value, style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.w600, color: Colors.black54)),
                            );
                          }).toList(),
                          onChanged: (_) {},
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const Gap(20),

            // Amount field
            _buildFormField(
              label: "Jumlah Transfer (Rp)",
              child: TextFormField(
                initialValue: "Rp. 0,00",
                style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.w600, color: Colors.black54),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFE0E0E0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                keyboardType: TextInputType.number,
              ),
            ),

            const Gap(20),

            // Notes field
            _buildFormField(
              label: "Catatan (Opsional)",
              child: TextFormField(
                maxLines: 3,
                style: AppTextStyles.dmSans14w500.copyWith(color: Colors.black87),
                decoration: InputDecoration(
                  hintText: "Contoh: DP Lunas, Minta Stik Khusus...",
                  hintStyle: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.w600, color: Colors.black54),
                  filled: true,
                  fillColor: const Color(0xFFE0E0E0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
              ),
            ),

            const Gap(24),
            const Divider(color: Color(0xFFEEEEEE), height: 1),
            const Gap(16),

            // Actions
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFBDBDBD),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text("Batal", style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: Colors.black87)),
                  ),
                ),
                const Gap(16),
                Expanded(
                  flex: 1, // Giving same width to both buttons
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Transfer diproses (Simulasi)")),
                      );
                    },
                    icon: const Icon(Icons.swap_horiz_rounded, size: 20, color: Colors.white),
                    label: Text("Transfer Sekarang", style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.dmSansBold.copyWith(fontSize: 12.0, color: KeuanganColors.primaryBlack),
        ),
        const Gap(8),
        child,
      ],
    );
  }
}
