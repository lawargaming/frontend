// [FILE: lib/src/pajak/screens/pajak_screen.dart]
// Pengaturan Pajak & Biaya Layanan — Matching mockup table layout

import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';

// Models & Services
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/pajak/models/pajak.dart';
import 'package:produk_coba_coba/services/pajak_service.dart';
import 'package:produk_coba_coba/services/auth_service.dart';

// Navigation
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// Widget
import 'package:produk_coba_coba/src/pajak/screens/tambah_pajak_widget.dart';
import 'package:produk_coba_coba/src/pajak/screens/simulasi_pajak_widget.dart';

import '../../shared/widgets/app_overlay_dialog.dart';

// =============================================================================
// ARGUMENTS
// =============================================================================
class PajakScreenArguments {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const PajakScreenArguments({required this.profile, required this.tenant, required this.pengguna});
}

// =============================================================================
// CONFIG
// =============================================================================
class _Config {
  static const double tabletBreakpoint = 800.0;
  static const double phoneBreakpoint = 600.0;
  static const double sidebarWidth = 270.0;
  static const Duration animDuration = Duration(milliseconds: 350);
  static const Curve animCurve = Curves.easeInOutCubicEmphasized;
}

class _Colors {
  static const Color bg = Color(0xFFF5F6FA);
  static const Color headerBg = Color(0xFF2D2D2D);
  static const Color headerText = Colors.white;
  static const Color rowAlt = Color(0xFFF9F9F9);
  static const Color border = Color(0xFFE8E8E8);
  static const Color activeGreen = Color(0xFF4CAF50);
}

// =============================================================================
// MAIN SCREEN
// =============================================================================
class PajakScreen extends StatefulWidget {
  final PajakScreenArguments args;
  const PajakScreen({super.key, required this.args});
  @override
  State<PajakScreen> createState() => _PajakScreenState();
}

enum _PajakTypeFilter {
  all,
  produk,
  transaksi,
}

class _PajakScreenState extends State<PajakScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final PajakService _pajakService = PajakService();
  bool _isSidebarOpen = true;

  List<Pajak> _listPajak = [];
  bool _isLoading = true;
  String? _error;
  _PajakTypeFilter _selectedTypeFilter = _PajakTypeFilter.all;

  List<Pajak> get _filteredListPajak {
    switch (_selectedTypeFilter) {
      case _PajakTypeFilter.all:
        return _listPajak;
      case _PajakTypeFilter.produk:
        return _listPajak.where((item) => item.tipePajak).toList();
      case _PajakTypeFilter.transaksi:
        return _listPajak.where((item) => !item.tipePajak).toList();
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchPajak();
  }

  // ─── DATA FETCHING ───
  Future<void> _fetchPajak() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _pajakService.getAll(widget.args.tenant.id);
      if (mounted) setState(() { _listPajak = data; _isLoading = false; });
    } catch (e) {
      developer.log('Error fetching pajak: $e', name: 'PajakScreen');
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  // ─── DELETE ───
  Future<void> _deletePajak(Pajak pajak) async {
    final confirm = await AppOverlayDialog.showConfirm(
      context,
      title: 'Hapus Pajak',
      message: 'Apakah Anda yakin ingin menghapus "${pajak.namaPajak}"?',
      confirmText: 'Hapus',
      cancelText: 'Batal',
    );

    if (confirm == true && pajak.id != null) {
      try {
        await _pajakService.delete(pajak.id!);
        HapticFeedback.mediumImpact();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${pajak.namaPajak}" berhasil dihapus'), backgroundColor: _Colors.activeGreen),
          );
          _fetchPajak();
        }
      } catch (e) {
        if (mounted) {
          AppOverlayDialog.showError(
            context,
            title: 'Gagal Hapus Pajak',
            message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
          );
        }
      }
    }
  }

  // ─── TOGGLE STATUS ───
  Future<void> _toggleStatus(Pajak pajak) async {
    if (pajak.id == null) return;
    try {
      await _pajakService.toggleStatus(pajak.id!, !pajak.statusPajak);
      HapticFeedback.selectionClick();
      _fetchPajak();
    } catch (e) {
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: 'Gagal Toggle Status',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
      }
    }
  }

  // ─── OPEN ADD/EDIT FORM ───
  void _openForm({Pajak? existing}) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => TambahPajakWidget(
        tenantID: widget.args.tenant.id,
        existing: existing,
      ),
    );

    if (result == true) {
      _fetchPajak();
    }
  }

  // ─── NAVIGATION ───
  void _navigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/pajak',
      profile: widget.args.profile,
      tenant: widget.args.tenant,
      pengguna: widget.args.pengguna,
      scaffoldKey: _scaffoldKey,
    );
  }

  Future<void> _handleLogout() async {
    await AuthService().logout();
    if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  // ─── BUILD ───
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= _Config.tabletBreakpoint;
        final isPhone = constraints.maxWidth < _Config.phoneBreakpoint;

        final sidebar = MasterSidebar(
          tenant: widget.args.tenant,
          pengguna: widget.args.pengguna,
          activeMenu: SidebarMenu.pengaturan,
          onNavigate: _navigateTo,
          onLogout: _handleLogout,
          isCompact: isLargeScreen && !_isSidebarOpen,
        );

        if (isLargeScreen) {
          return Scaffold(
            resizeToAvoidBottomInset: false,
            key: _scaffoldKey,
            backgroundColor: _Colors.bg,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: _Config.animDuration,
                  curve: _Config.animCurve,
                  width: _isSidebarOpen ? _Config.sidebarWidth : 0,
                  child: ClipRect(
                    child: OverflowBox(
                      minWidth: _Config.sidebarWidth,
                      maxWidth: _Config.sidebarWidth,
                      alignment: Alignment.topLeft,
                      child: sidebar,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _buildDesktopHeader(),
                      Expanded(child: _buildContent(isLargeScreen, isPhone: false)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Mobile layout
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: _Colors.bg,
          appBar: AppBar(
            title: Text('Pajak & Biaya Layanan', style: AppTextStyles.dmSansW600),
            elevation: 0,
          ),
          drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
          body: _buildContent(isLargeScreen, isPhone: isPhone),
          bottomNavigationBar: isPhone ? _buildPhoneBottomActionBar() : null,
          floatingActionButton: isPhone
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Pajak'),
                  backgroundColor: const Color(0xFF333333),
                  foregroundColor: Colors.white,
                ),
        );
      },
    );
  }

  // ─── DESKTOP HEADER ───
  Widget _buildDesktopHeader() {
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now);

    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _isSidebarOpen = !_isSidebarOpen);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(_isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded, size: 24),
            ),
          ),
          const SizedBox(width: 16),
          Icon(Icons.calendar_today_rounded, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(formattedDate, style: AppTextStyles.dmSans15w500),
          const Spacer(),
          Stack(
            children: [
              Icon(Icons.notifications_outlined, size: 24, color: Colors.grey[600]),
              Positioned(
                right: 0, top: 0,
                child: Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── CONTENT AREA ───
  Widget _buildContent(bool isLargeScreen, {required bool isPhone}) {
    final visiblePajak = isPhone ? _filteredListPajak : _listPajak;

    return RefreshIndicator(
      onRefresh: _fetchPajak,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isLargeScreen ? 28 : 16,
          isLargeScreen ? 28 : 16,
          isLargeScreen ? 28 : 16,
          isLargeScreen ? 16 : isPhone ? 20 : 100,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + Button row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isLargeScreen) ...[
                  ElevatedButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text('Tambah Pajak Baru', style: AppTextStyles.dmSansW600),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF333333),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () => _openSimulasiSheet(),
                    icon: const Icon(Icons.calculate_rounded, size: 18),
                    label: Text('Simulasi Pajak', style: AppTextStyles.dmSansW600),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF333333),
                      side: const BorderSide(color: Color(0xFF333333)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),

            // ── SIMULASI PANEL (embed di desktop/tablet) ──
            if (isLargeScreen) ...[
              SimulasiPajakWidget(tenantID: widget.args.tenant.id),
              const SizedBox(height: 28),
            ],
            if (isPhone && _listPajak.isNotEmpty) ...[
              _buildTypeFilterSection(),
              const SizedBox(height: 20),
            ],

            // Table or Loading/Error state
            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()))
            else if (_error != null)
              _buildErrorState()
            else if (_listPajak.isEmpty)
              _buildEmptyState()
            else if (visiblePajak.isEmpty)
              _buildFilteredEmptyState()
            else
              _buildTable(isLargeScreen, isPhone: isPhone),
          ],
        ),
      ),
    );
  }

  // ─── TABLE / LIST ───
  Widget _buildTable(bool isLargeScreen, {required bool isPhone}) {
    if (!isLargeScreen) {
      final visiblePajak = isPhone ? _filteredListPajak : _listPajak;

      // Modern Mobile List View
      return Column(
        children: List.generate(visiblePajak.length, (index) {
          final pajak = visiblePajak[index];
          return isPhone ? _buildPhoneCard(pajak) : _buildMobileCard(pajak);
        }),
      );
    }

    // Modern Desktop Table View
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _Colors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            // Header Row
            Container(
              color: _Colors.headerBg,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Row(
                children: [
                  _headerCell('Nama Pajak', flex: 3),
                  _headerCell('Tarif', flex: 2),
                  _headerCell('Tipe', flex: 3),
                  _headerCell('Prioritas', flex: 2),
                  _headerCell('Status', flex: 2),
                  _headerCell('Aksi', flex: 2),
                ],
              ),
            ),
            // Data Rows
            ...List.generate(_listPajak.length, (index) {
              final pajak = _listPajak[index];
              final isAlt = index.isOdd;
              return _buildDesktopRow(pajak, isAlt);
            }),
          ],
        ),
      ),
    );
  }

  Widget _headerCell(String label, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        style: AppTextStyles.dmSans13w600.copyWith(color: _Colors.headerText),
      ),
    );
  }

  Widget _buildTypeFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori Tipe Pajak',
          style: AppTextStyles.dmSans13w600Header,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Row(
            children: _PajakTypeFilter.values.map((filter) {
              final isSelected = filter == _selectedTypeFilter;

              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedTypeFilter = filter),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF333333) : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _filterLabel(filter),
                      style: AppTextStyles.dmSans13w600.copyWith(
                        color: isSelected ? Colors.white : const Color(0xFF6B7280),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  String _filterLabel(_PajakTypeFilter filter) {
    switch (filter) {
      case _PajakTypeFilter.all:
        return 'Semua';
      case _PajakTypeFilter.produk:
        return 'Produk';
      case _PajakTypeFilter.transaksi:
        return 'Transaksi';
    }
  }

  // ── Buka Simulasi Sheet ──
  void _openSimulasiSheet() {
    showSimulasiPajakSheet(context, tenantID: widget.args.tenant.id);
  }

  Widget _buildPhoneBottomActionBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        child: Row(
          children: [
            // Tombol Simulasi
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: _openSimulasiSheet,
                icon: const Icon(Icons.calculate_rounded, size: 18),
                label: Text('Simulasi', style: AppTextStyles.dmSans13w600),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF333333),
                  side: const BorderSide(color: Color(0xFFD1D5DB)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Tombol Tambah
            Expanded(
              flex: 3,
              child: ElevatedButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: Text('Tambah Pajak', style: AppTextStyles.dmSansW600),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF333333),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _Colors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.filter_alt_off_outlined, size: 52, color: Colors.grey[350]),
          const SizedBox(height: 14),
          Text(
            'Belum ada pajak pada kategori ${_filterLabel(_selectedTypeFilter).toLowerCase()}',
            style: AppTextStyles.dmSans16w600.copyWith(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Coba pindah kategori atau tambahkan pajak baru.',
            style: AppTextStyles.dmSans13.copyWith(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ─── PHONE CARD VIEW (SIMPLE MOBILE UI) ───
  Widget _buildPhoneCard(Pajak pajak) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _openForm(existing: pajak),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        pajak.namaPajak,
                        style: AppTextStyles.dmSans16w600.copyWith(
                          color: const Color(0xFF111827),
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildPhoneStatusChip(pajak),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildPhoneBadge(
                      icon: Icons.percent_rounded,
                      label: pajak.tarifLabel,
                    ),
                    _buildPhoneBadge(
                      icon: Icons.flag_rounded,
                      label: pajak.prioritasLabel,
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: Color(0xFFE5E7EB)),
                ),
                _buildPhoneInfoRow(
                  title: 'Tipe Pajak',
                  value: pajak.tipePajakLabel,
                  description: pajak.tipePajakDescription,
                ),
                const SizedBox(height: 12),
                _buildPhoneInfoRow(
                  title: 'Model Hitung',
                  value: pajak.modelLabelId,
                  description: pajak.modelDescription,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildPhoneActionButton(
                        icon: Icons.edit_outlined,
                        label: 'Edit',
                        onTap: () => _openForm(existing: pajak),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildPhoneActionButton(
                        icon: Icons.delete_outline_rounded,
                        label: 'Hapus',
                        onTap: () => _deletePajak(pajak),
                        isDanger: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneBadge({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF4B5563)),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.w600_12.copyWith(color: const Color(0xFF111827)),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneStatusChip(Pajak pajak) {
    final foregroundColor = pajak.statusPajak ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
    final backgroundColor = pajak.statusPajak ? const Color(0xFFE8F5E9) : const Color(0xFFFEEBEE);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        pajak.statusLabel,
        style: AppTextStyles.w600_12.copyWith(color: foregroundColor),
      ),
    );
  }

  Widget _buildPhoneInfoRow({
    required String title,
    required String value,
    required String description,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.dmSans13w600Header,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                value,
                style: AppTextStyles.w600_12.copyWith(color: const Color(0xFF111827)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: AppTextStyles.bodySmall.copyWith(
            color: const Color(0xFF6B7280),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDanger = false,
  }) {
    final foregroundColor = isDanger ? const Color(0xFFC62828) : const Color(0xFF374151);
    final borderColor = isDanger ? const Color(0xFFF5C2C7) : const Color(0xFFD1D5DB);

    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: foregroundColor),
      label: Text(
        label,
        style: AppTextStyles.dmSans13w600.copyWith(color: foregroundColor),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ─── COMPACT CARD VIEW (TABLET / SMALL DESKTOP) ───
  Widget _buildMobileCard(Pajak pajak) {
    final modelLabel = pajak.modelPerhitungan == 1
        ? 'Inklusif'
        : pajak.modelPerhitungan == 2
            ? 'Add-on (Eks.)'
            : 'Compound';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F0F0), width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => _openForm(existing: pajak),
          borderRadius: BorderRadius.circular(20),
          highlightColor: Colors.grey.withValues(alpha: 0.05),
          splashColor: Colors.grey.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Nama Pajak & Status Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B1B1B).withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.receipt_long_rounded, size: 20, color: Color(0xFF1B1B1B)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              pajak.namaPajak,
                              style: AppTextStyles.heading1.copyWith(fontSize: 16.0, color: const Color(0xFF1B1B1B),
                                letterSpacing: -0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _toggleStatus(pajak),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: pajak.statusPajak ? const Color(0xFFE8F5E9) : const Color(0xFFFEEBEE),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: pajak.statusPajak ? const Color(0xFFC8E6C9) : const Color(0xFFFFCDD2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6, height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: pajak.statusPajak ? const Color(0xFF4CAF50) : const Color(0xFFE53935),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              pajak.statusLabel,
                              style: AppTextStyles.w600_16.copyWith(fontSize: 12.0, color: pajak.statusPajak ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // Info Grid
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB), // Subtle Gray background
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      _buildMobileAttributeCard(Icons.percent_rounded, 'Tarif', pajak.tarifLabel),
                      Container(width: 1, height: 32, color: Colors.grey.withValues(alpha: 0.2), margin: const EdgeInsets.symmetric(horizontal: 16)),
                      _buildMobileAttributeCard(
                        pajak.tipePajak ? Icons.inventory_2_rounded : Icons.receipt_rounded,
                        'Tipe',
                        pajak.tipePajakLabel,
                      ),
                      Container(width: 1, height: 32, color: Colors.grey.withValues(alpha: 0.2), margin: const EdgeInsets.symmetric(horizontal: 16)),
                      _buildMobileAttributeCard(Icons.layers_rounded, 'Model', modelLabel),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pilih opsi',
                      style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[400], fontWeight: FontWeight.w500),
                    ),
                    Row(
                      children: [
                        _buildActionButton(
                          icon: Icons.edit_rounded, 
                          color: const Color(0xFF1B1B1B), 
                          onTap: () => _openForm(existing: pajak)
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          icon: Icons.delete_outline_rounded, 
                          color: const Color(0xFFE53935), 
                          onTap: () => _deletePajak(pajak),
                          isDanger: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileAttributeCard(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                label, 
                style: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[500], fontWeight: FontWeight.w500)
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value, 
            style: AppTextStyles.w600_13.copyWith(color: const Color(0xFF1B1B1B)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({required IconData icon, required Color color, required VoidCallback onTap, bool isDanger = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDanger ? const Color(0xFFFEEBEE) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }

  // ─── DESKTOP ROW VIEW ───
  Widget _buildDesktopRow(Pajak pajak, bool isAlt) {
    final modelLabel = pajak.modelPerhitungan == 1
        ? 'Inklusif'
        : pajak.modelPerhitungan == 2
            ? 'Add-on (Eksklusif)'
            : 'Compound';

    return Container(
      color: isAlt ? _Colors.rowAlt : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          // Nama Pajak
          Expanded(
            flex: 3,
            child: Text(
              pajak.namaPajak,
              style: AppTextStyles.dmSans14w500,
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
          ),

          // Tarif
          Expanded(
            flex: 2,
            child: Text(
              pajak.tarifLabel,
              style: AppTextStyles.dmSans14,
            ),
          ),

          // Tipe (Pajak + Model)
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: pajak.tipePajak ? const Color(0xFFE3F2FD) : const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    pajak.tipePajakLabel,
                    style: AppTextStyles.dmSansW600.copyWith(
                      fontSize: 11.0,
                      color: pajak.tipePajak ? const Color(0xFF1565C0) : const Color(0xFFE65100),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  modelLabel,
                  style: AppTextStyles.dmSans13.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),

          // Prioritas
          Expanded(
            flex: 2,
            child: Text(
              '${pajak.prioritas}',
              style: AppTextStyles.dmSans14,
            ),
          ),

          // Status
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: () => _toggleStatus(pajak),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: pajak.statusPajak
                      ? _Colors.activeGreen.withValues(alpha: 0.1)
                      : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pajak.statusLabel,
                  style: AppTextStyles.dmSansW600.copyWith(fontSize: 12.0, color: pajak.statusPajak ? _Colors.activeGreen : Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          // Aksi
          Expanded(
            flex: 2,
            child: Row(
              children: [
                InkWell(
                  onTap: () => _openForm(existing: pajak),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.edit_outlined, size: 20, color: Colors.grey[700]),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _deletePajak(pajak),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red[400]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // ─── EMPTY STATE ───
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _Colors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('Belum ada data pajak', style: AppTextStyles.dmSans16w600.copyWith(color: Colors.grey[500])),
          const SizedBox(height: 8),
          Text('Tekan "Tambah Pajak Baru" untuk menambahkan.', style: AppTextStyles.dmSans13.copyWith(color: Colors.grey[400])),
        ],
      ),
    );
  }

  // ─── ERROR STATE ───
  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
          const SizedBox(height: 12),
          Text('Gagal memuat data', style: AppTextStyles.dmSans16w600.copyWith(color: Colors.red[400])),
          const SizedBox(height: 8),
          Text(_error ?? '', style: AppTextStyles.dmSans12w600.copyWith(color: Colors.grey[500], fontWeight: FontWeight.w400), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _fetchPajak,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF333333), foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }
}
