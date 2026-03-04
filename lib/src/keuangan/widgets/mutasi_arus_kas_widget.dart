import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';

import 'package:produk_coba_coba/src/keuangan/screens/keuangan_dashboard_screen.dart';

// =============================================================================
// TAB 2: MUTASI ARUS KAS — Table-style dengan filter & pagination
// =============================================================================
class MutasiArusKasTab extends StatefulWidget {
  final String tenantID;
  const MutasiArusKasTab({super.key, required this.tenantID});

  @override
  State<MutasiArusKasTab> createState() => _MutasiArusKasTabState();
}

class _MutasiArusKasTabState extends State<MutasiArusKasTab> {
  int _selectedFilter = 0; // 0=Semua, 1=Uang Masuk, 2=Uang Keluar
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Enterprise Pattern: Pindahkan render berat komponen ke frame berikutnya
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    });
  }

  // Sample data
  final List<_MutasiData> _allData = [
    _MutasiData(tanggal: "2025-10-28", tipeMutasi: "Masuk", kategori: "Penjualan", deskripsi: "Setoran harian Outlet A", akun: "Bank BCA", jumlah: "+ Rp. 5.000.000,00", isIncome: true),
    _MutasiData(tanggal: "2025-10-28", tipeMutasi: "Keluar", kategori: "Pembelian Stok", deskripsi: "Beli Kopi Arabika", akun: "Bank BCA", jumlah: "- Rp.500.000,00", isIncome: false),
    _MutasiData(tanggal: "2025-10-28", tipeMutasi: "Masuk", kategori: "Payment Gateway", deskripsi: "Pencairan Dana Xendit", akun: "Bank BCA", jumlah: "+ Rp. 2.450.000,00", isIncome: true),
    _MutasiData(tanggal: "2025-10-28", tipeMutasi: "Keluar", kategori: "Listrik & Air", deskripsi: "Token Listrik", akun: "Kas Kecil", jumlah: "- Rp.700.000,00", isIncome: false),
    _MutasiData(tanggal: "2025-10-28", tipeMutasi: "Keluar", kategori: "Transfer", deskripsi: "Topup Kas Kecil", akun: "Bank BCA", jumlah: "- Rp.1.000.000,00", isIncome: false),
  ];

  List<_MutasiData> get _filteredData {
    if (_selectedFilter == 1) return _allData.where((d) => d.isIncome).toList();
    if (_selectedFilter == 2) return _allData.where((d) => !d.isIncome).toList();
    return _allData;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _MutasiArusKasSkeleton();
    }

    final isLargeScreen = MediaQuery.of(context).size.width >= 800;
    final data = _filteredData;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(isLargeScreen ? 24 : 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- HEADER: Title + Filters + Download ---
                  if (isLargeScreen)
                    Row(
                      children: [
                        Text("Laporan Mutasi Arus Kas", style: AppTextStyles.dmSans16w600.copyWith(fontWeight: FontWeight.bold, color: KeuanganColors.primaryBlack)),
                        const Gap(16),
                        Flexible(child: _buildFilterChips()),
                        const Spacer(),
                        _buildDownloadButton(),
                      ],
                    )
                  else ...[
                    Text("Laporan Mutasi Arus Kas", style: AppTextStyles.dmSans15w600.copyWith(fontWeight: FontWeight.bold, color: KeuanganColors.primaryBlack)),
                    const Gap(12),
                    // Filter Chips and Download Button stack on Mobile to prevent overflow
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildFilterChips(),
                        const Gap(12),
                        _buildDownloadButton(),
                      ],
                    ),
                  ],

                  const Gap(16),

                  // --- CONTENT: Table ---
                  if (isLargeScreen)
                    _buildDesktopTable(data)
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: 850, // Minimum table width for mobile to prevent overflow
                        child: _buildDesktopTable(data),
                      ),
                    ),

                  const Gap(16),

                  // --- FOOTER: Pagination ---
                  if (isLargeScreen)
                    Row(
                      children: [
                        Text("menampilkan ${data.length} dari 124 Transaksi", style: AppTextStyles.dmSans12w600.copyWith(color: KeuanganColors.textGrey, fontWeight: FontWeight.w400)),
                        const Spacer(),
                        SizedBox(
                          width: 250,
                          child: _buildPaginationButtons(),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        Text("menampilkan ${data.length} dari 124 Transaksi", style: AppTextStyles.dmSans12w600.copyWith(color: KeuanganColors.textGrey, fontWeight: FontWeight.w400)),
                        const Gap(12),
                        SizedBox(
                          width: double.infinity,
                          child: _buildPaginationButtons(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- Filter Chips ---
  Widget _buildFilterChips() {
    final labels = ["Semua", "Uang Masuk", "Uang Keluar"];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(labels.length, (i) {
            final isSelected = _selectedFilter == i;
            return GestureDetector(
            onTap: () => setState(() => _selectedFilter = i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? KeuanganColors.primaryBlack : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                labels[i],
                style: AppTextStyles.dmSansW600.copyWith(fontSize: 12.0, color: isSelected ? Colors.white : KeuanganColors.primaryBlack),
              ),
            ),
          );
        }),
      ),
    ));
  }

  // --- Pagination Buttons Extracted ---
  Widget _buildPaginationButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          flex: 1,
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: KeuanganColors.primaryBlack,
              side: BorderSide(color: Colors.grey.shade300),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text("Previous", style: AppTextStyles.dmSans12w600),
          ),
        ),
        const Gap(8),
        Expanded(
          flex: 1,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: KeuanganColors.primaryBlack,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            child: Text("Next", style: AppTextStyles.dmSans12w600.copyWith(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // --- Download CSV Button ---
  Widget _buildDownloadButton() {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: const Icon(Icons.download_rounded, size: 16),
      label: Text("Download Laporan CSV", style: AppTextStyles.dmSans13w600),
      style: OutlinedButton.styleFrom(
        foregroundColor: KeuanganColors.primaryBlack,
        side: BorderSide(color: Colors.grey.shade300),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // --- Desktop Table ---
  Widget _buildDesktopTable(List<_MutasiData> data) {
    return Column(
      children: [
        // Table header
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FD),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              _tableHeader("TANGGAL", flex: 2),
              _tableHeader("TIPE MUTASI", flex: 2),
              _tableHeader("KATEGORI", flex: 2),
              _tableHeader("DESKRIPSI", flex: 3),
              _tableHeader("AKUN", flex: 2),
              _tableHeader("JUMLAH", flex: 2, align: TextAlign.right),
            ],
          ),
        ),

        // Table rows
        ...data.map((d) => Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
          ),
          child: Row(
            children: [
              _tableCell(d.tanggal, flex: 2),
              Expanded(flex: 2, child: _tipeMutasiBadge(d.tipeMutasi, d.isIncome)),
              _tableCell(d.kategori, flex: 2),
              _tableCell(d.deskripsi, flex: 3),
              _tableCell(d.akun, flex: 2),
              Expanded(
                flex: 2,
                child: Text(
                  d.jumlah,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.dmSansBold.copyWith(fontSize: 13.0, color: d.isIncome ? KeuanganColors.accentGreen : KeuanganColors.accentRed),
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  Widget _tableHeader(String text, {required int flex, TextAlign align = TextAlign.left}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        style: AppTextStyles.dmSans11w600Grey.copyWith(fontWeight: FontWeight.bold, color: KeuanganColors.textGrey, letterSpacing: 0.5),
      ),
    );
  }

  Widget _tableCell(String text, {required int flex}) {
    return Expanded(
      flex: flex,
      child: Text(text, style: AppTextStyles.dmSans13.copyWith(color: KeuanganColors.primaryBlack)),
    );
  }

  Widget _tipeMutasiBadge(String label, bool isIncome) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isIncome ? KeuanganColors.accentGreen.withOpacity(0.12) : KeuanganColors.accentRed.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: AppTextStyles.dmSansBold.copyWith(fontSize: 12.0, color: isIncome ? KeuanganColors.accentGreen : KeuanganColors.accentRed),
        ),
      ),
    );
  }

  }

// --- Data Model ---
class _MutasiData {
  final String tanggal, tipeMutasi, kategori, deskripsi, akun, jumlah;
  final bool isIncome;

  const _MutasiData({
    required this.tanggal,
    required this.tipeMutasi,
    required this.kategori,
    required this.deskripsi,
    required this.akun,
    required this.jumlah,
    required this.isIncome,
  });
}

// =============================================================================
// SKELETON LOADING
// =============================================================================
class _MutasiArusKasSkeleton extends StatelessWidget {
  const _MutasiArusKasSkeleton();

  @override
  Widget build(BuildContext context) {
    final isLargeScreen = MediaQuery.of(context).size.width >= 800;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(isLargeScreen ? 24 : 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Skeleton
              if (isLargeScreen)
                Row(
                  children: [
                    Container(width: 200, height: 20, color: Colors.white),
                    const Gap(16),
                    Container(width: 250, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
                    const Spacer(),
                    Container(width: 120, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10))),
                  ],
                )
              else ...[
                Container(width: 200, height: 20, color: Colors.white),
                const Gap(12),
                Row(
                  children: [
                    Expanded(child: Container(height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)))),
                    const Gap(8),
                    Container(width: 120, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10))),
                  ],
                ),
              ],
              
              const Gap(16),
              
              // Table / Cards Skeleton
              if (isLargeScreen)
                Column(
                  children: [
                    Container(height: 48, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
                    const Gap(8),
                    ...List.generate(5, (index) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      height: 56,
                      color: Colors.white,
                    ))
                  ],
                )
              else
                Column(
                  children: List.generate(5, (index) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    height: 100,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  )),
                ),
                
              const Gap(16),
              
              // Footer Skeleton
              if (isLargeScreen)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(width: 200, height: 16, color: Colors.white),
                    Row(
                      children: [
                        Container(width: 80, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
                        const Gap(8),
                        Container(width: 80, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
                      ],
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    Container(width: 200, height: 16, color: Colors.white),
                    const Gap(12),
                    Row(
                      children: [
                        Expanded(child: Container(height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)))),
                        const Gap(8),
                        Expanded(child: Container(height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)))),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
