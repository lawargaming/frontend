import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Untuk HapticFeedback

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';



import 'package:produk_coba_coba/services/auth_service.dart';

// --- MODEL IMPORTS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';

// --- TAB IMPORTS ---
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/tipe_aset_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/timeline_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/riwayat_sesi_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/aset_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/tarif_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/widgets/create_booking_dialog.dart';

// --- ARCHITECTURE IMPORT ---
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// =============================================================================
// 1. CONFIGURATION & ARGUMENTS
// =============================================================================

class BookingDashboardArguments {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const BookingDashboardArguments({
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });
}

class DashboardConfig {
  static const double tabletBreakpoint = 800.0;
  static const double sidebarWidth = 270.0;
  static const Duration animationDuration = Duration(milliseconds: 300); // Dipercepat sedikit
  static const Curve animationCurve = Curves.easeOutQuad; // Curve yang lebih ringan kalkulasinya

  // Premium Color Palette
  static const Color bgScaffold = Color(0xFFF4F7FE); // Off-White Premium
  static const Color primaryBlack = Color(0xFF1B254B); // Deep Navy Black
  static const Color accentBlue = Color(0xFF4318FF); // Modern Purple-Blue
  static const Color textGrey = Color(0xFFA3AED0); // Soft Grey
}

// =============================================================================
// 2. MAIN SCREEN (STATEFUL)
// =============================================================================

class BookingDashboardScreen extends StatefulWidget {
  final BookingDashboardArguments args;

  const BookingDashboardScreen({
    super.key,
    required this.args,
  });

  @override
  State<BookingDashboardScreen> createState() => _BookingDashboardScreenState();
}

class _BookingDashboardScreenState extends State<BookingDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();

  // UI State
  bool _isSidebarOpen = true;
  bool _isReloading = false;
  bool _isLoading = true; // [NEW] Initial skeleton loader state
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _tabController = TabController(length: 5, vsync: this);
    
    // Enterprise Pattern: Pindahkan render berat TabView ke frame berikutnya (Frame Yielding)
    // Ini mengizinkan Skeleton Loader tergambar instant di Frame ke-1 (60fps), 
    // sebelum TabBarView & Widget Chart memblokir Main Thread di Frame ke-2.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- LOGIC: DATE RESTRICTION & NAVIGATION ---

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  void _onDateChanged(DateTime newDate) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(newDate.year, newDate.month, newDate.day);

    if (target.isBefore(today)) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.history_toggle_off, color: Colors.white),
                const Gap(10),
                const Text("Tidak dapat melihat jadwal masa lalu."),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.redAccent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(milliseconds: 1500),
          )
      );
      return;
    }

    // Optimization: Skip loading state if widget is not mounted to prevent errors
    if (!mounted) return;

    // Trigger instant reload without artificial delay!
    setState(() {
      _selectedDate = newDate;
      // We don't need _isReloading true/false wrapper if there is no delay. 
      // The child tabs will detect the new date and fetch from cache instantly.
    });
  }

  // --- BUSINESS LOGIC ---

  void _navigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/booking_list',
      profile: widget.args.profile,
      tenant: widget.args.tenant,
      pengguna: widget.args.pengguna,
      scaffoldKey: _scaffoldKey,
    );
  }

  void _showCreateReservation() async {
    HapticFeedback.lightImpact();
    // Gunakan Future.microtask untuk memastikan dialog tidak blocking frame render
    await Future.microtask(() async {
      final result = await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => CreateBookingDialog(
          tenantID: widget.args.tenant.id ?? '',
          penggunaID: widget.args.pengguna.id ?? '',
          initialDate: _selectedDate,
        ),
      );

      if (result == true && mounted) {
        _onDateChanged(_selectedDate); // Trigger reload
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Reservasi berhasil dibuat"), backgroundColor: Colors.green));
      }
    });
  }

  // --- UI BUILDER ---

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= DashboardConfig.tabletBreakpoint;

        final sidebar = MasterSidebar(
          tenant: widget.args.tenant,
          pengguna: widget.args.pengguna,
          activeMenu: SidebarMenu.booking, // [PENTING] Set menu jadi 'Booking'
          onNavigate: _navigateTo,         // Pakai fungsi navigasi baru tadi
          onLogout: () async {
            await AuthService().logout();
            if (mounted) Navigator.pushReplacementNamed(context, '/');
          },
          // Logika Compact: Compact jika layar besar TAPI sidebar sedang ditutup
          isCompact: isLargeScreen && !_isSidebarOpen,
        );

        // OPTIMISASI 1: Extract bodyContent untuk code cleanliness
        final bodyContent = _isLoading ? _buildDashboardSkeleton(isLargeScreen) : Column(
          children: [
            // --- 1. TOOLBAR AREA ---
            Container(
              margin: EdgeInsets.all(isLargeScreen ? 24 : 16),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: isLargeScreen
                  ? Row(
                children: [
                  _buildPageTitle(),
                  const Spacer(),
                  _buildDateNavigator(),
                  const Gap(16),
                  _buildDesktopActions(),
                ],
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPageTitle(),
                  const Gap(20),
                  Row(
                    children: [
                      Expanded(child: _buildDateNavigator()),
                      const Gap(12),
                      _buildFilterButton(),
                    ],
                  ),
                  const Gap(12),
                  SizedBox(
                    width: double.infinity,
                    child: _buildAddReservationButton(fullWidth: true),
                  ),
                ],
              ),
            ),

            // --- 2. MODERN TAB BAR ---
            Container(
              margin: EdgeInsets.symmetric(horizontal: isLargeScreen ? 24 : 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start, // Fix untuk Flutter terbaru
                labelColor: DashboardConfig.accentBlue,
                unselectedLabelColor: DashboardConfig.textGrey,
                indicatorColor: DashboardConfig.accentBlue,
                indicatorSize: TabBarIndicatorSize.label,
                indicatorWeight: 3,
                dividerColor: Colors.transparent,
                labelStyle: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold),
                unselectedLabelStyle: AppTextStyles.dmSans14w500,
                tabs: const [
                  Tab(text: "Timeline"),
                  Tab(text: "Riwayat"),
                  Tab(text: "Aset"),
                  Tab(text: "Tarif"),
                  Tab(text: "Tipe Aset"),
                ],
              ),
            ),

            const Gap(16),

            // --- 3. TAB CONTENT (HEAVY PART) ---
            Expanded(
              child: _isReloading
                  ? _buildSkeletonLoading()
                  :
              // OPTIMISASI 2: RepaintBoundary
              // Memastikan saat Sidebar animasi/toggle, isi Tab TIDAK digambar ulang.
              // Ini menghemat GPU usage secara drastis di HP low-end.
              RepaintBoundary(
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(), // Disable swipe untuk mencegah konflik scroll timeline
                  children: [
                    // Menggunakan Key unik agar Tab me-refresh data saat tanggal berubah
                    TimelineTab(
                        key: ValueKey("timeline_${_selectedDate.millisecondsSinceEpoch}"),
                        tenantID: widget.args.tenant.id ?? '',
                        selectedDate: _selectedDate
                    ),
                    RiwayatSesiTab(
                        key: ValueKey("riwayat_${_selectedDate.millisecondsSinceEpoch}"),
                        tenantID: widget.args.tenant.id ?? '',
                        selectedDate: _selectedDate
                    ),
                    // Tab statis tidak perlu Key tanggal karena datanya master data
                    AsetListTab(tenantID: widget.args.tenant.id ?? ''),
                    TarifListTab(tenantID: widget.args.tenant.id ?? ''),
                    TipeAsetListTab(tenantID: widget.args.tenant.id ?? ''),
                  ],
                ),
              ),
            ),
          ],
        );

        // SCAFFOLD RENDER
        if (isLargeScreen) {
          return Scaffold(
            resizeToAvoidBottomInset: false,
            key: _scaffoldKey,
            backgroundColor: DashboardConfig.bgScaffold,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated Sidebar dengan RepaintBoundary
                RepaintBoundary(
                  child: AnimatedContainer(
                    duration: DashboardConfig.animationDuration,
                    curve: DashboardConfig.animationCurve,
                    width: _isSidebarOpen ? DashboardConfig.sidebarWidth : 0,
                    child: ClipRect(
                        child: OverflowBox(
                            maxWidth: DashboardConfig.sidebarWidth,
                            alignment: Alignment.topLeft,
                            child: sidebar
                        )
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _BookingDesktopHeader(
                        dateText: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                        isSidebarOpen: _isSidebarOpen,
                        onToggleSidebar: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                      ),
                      Expanded(child: bodyContent),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          return Scaffold(
            resizeToAvoidBottomInset: false,
            key: _scaffoldKey,
            backgroundColor: DashboardConfig.bgScaffold,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: const IconThemeData(color: DashboardConfig.primaryBlack),
              title: Text(
                DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                style: AppTextStyles.dmSansBold.copyWith(fontSize: 14.0, color: DashboardConfig.primaryBlack),
              ),
              centerTitle: false,
              actions: [
                IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded, color: DashboardConfig.textGrey)),
                const Gap(8),
              ],
            ),
            drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
            body: bodyContent,
          );
        }
      },
    );
  }

  // --- SKELETON LOADING UI ---
  Widget _buildDashboardSkeleton(bool isLargeScreen) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Toolbar Skeleton
            Container(
              margin: EdgeInsets.all(isLargeScreen ? 24 : 16),
              height: isLargeScreen ? 86 : 140,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            ),
            // TabBar Skeleton
            Container(
              margin: EdgeInsets.symmetric(horizontal: isLargeScreen ? 24 : 16),
              height: 48,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            ),
            const Gap(16),
            // Tab Content Skeleton
            Container(
              margin: EdgeInsets.symmetric(horizontal: isLargeScreen ? 24 : 16),
              height: 300,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            )
          ],
        ),
      ),
    );
  }

  // --- WIDGET COMPONENTS (Extracted for Performance) ---

  Widget _buildPageTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Manajemen Booking",
          style: AppTextStyles.dmSansBold.copyWith(fontSize: 24.0, color: DashboardConfig.primaryBlack,
              letterSpacing: -0.5),
        ),
        Text(
          "Kelola jadwal dan reservasi dengan mudah",
          style: AppTextStyles.dmSans14w500.copyWith(fontSize: 14.0, color: DashboardConfig.textGrey),
        ),
      ],
    );
  }

  Widget _buildDateNavigator() {
    return Container(
      height: 46,
      constraints: const BoxConstraints(maxWidth: 300), // Bounding box for Expanded children
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FE),
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(50),
              onTap: _isToday ? null : () => _onDateChanged(_selectedDate.subtract(const Duration(days: 1))),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: _isToday ? Colors.transparent : Colors.white,
                  shape: BoxShape.circle,
                  
                ),
                child: Icon(Icons.chevron_left_rounded, size: 20, color: _isToday ? DashboardConfig.textGrey : DashboardConfig.primaryBlack),
              ),
            ),
          ),

          Expanded(
            child: InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)), // Izinkan lihat history setahun ke belakang (opsional)
                    lastDate: DateTime(2030),
                    builder: (context, child) {
                      return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: DashboardConfig.accentBlue)), child: child!);
                    }
                );
                if (picked != null) _onDateChanged(picked);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_month_rounded, size: 18, color: DashboardConfig.accentBlue),
                  const Gap(8),
                  Flexible(
                    child: Text(
                      DateFormat('d MMM yyyy', 'id_ID').format(_selectedDate),
                      style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: DashboardConfig.primaryBlack),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(50),
              onTap: () => _onDateChanged(_selectedDate.add(const Duration(days: 1))),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chevron_right_rounded, size: 20, color: DashboardConfig.primaryBlack),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton() {
    return Container(
      height: 46,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: OutlinedButton.icon(
        onPressed: () {},
        icon: const Icon(Icons.filter_list_rounded, size: 18),
        label: const Text("Filter"),
        style: OutlinedButton.styleFrom(
            foregroundColor: DashboardConfig.primaryBlack,
            side: BorderSide(color: Colors.grey[200]!, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 16)
        ),
      ),
    );
  }

  Widget _buildAddReservationButton({bool fullWidth = false}) {
    return SizedBox(
      height: 46,
      child: ElevatedButton.icon(
        onPressed: _showCreateReservation,
        icon: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
        label: const Text("Reservasi Baru"),
        style: ElevatedButton.styleFrom(
            backgroundColor: DashboardConfig.accentBlue,
            foregroundColor: Colors.white,
            elevation: 4,
            shadowColor: DashboardConfig.accentBlue.withOpacity(0.4),
            padding: EdgeInsets.symmetric(horizontal: fullWidth ? 0 : 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: AppTextStyles.dmSansBold
        ),
      ),
    );
  }

  Widget _buildDesktopActions() {
    return Row(
      children: [
        _buildFilterButton(),
        const Gap(12),
        _buildAddReservationButton(),
      ],
    );
  }

  Widget _buildSkeletonLoading() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          children: [
            Container(height: 50, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12))),
            const Gap(16),
            Expanded(
              child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 3. WIDGETS (Header Only - Desktop)
// =============================================================================

class _BookingDesktopHeader extends StatelessWidget {
  final String dateText;
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;

  const _BookingDesktopHeader({
    required this.dateText,
    required this.isSidebarOpen,
    required this.onToggleSidebar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          // OPTIMISASI: Shadow lebih ringan
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onToggleSidebar,
            icon: Icon(isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded, color: DashboardConfig.primaryBlack),
            tooltip: "Toggle Sidebar",
          ),
          const Gap(24),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Hari Ini", style: AppTextStyles.dmSansW600.copyWith(fontSize: 12.0, color: DashboardConfig.textGrey)),
              Text(dateText, style: AppTextStyles.dmSansBold.copyWith(fontSize: 16.0, color: DashboardConfig.primaryBlack)),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: DashboardConfig.bgScaffold, shape: BoxShape.circle),
            child: const Icon(Icons.search_rounded, size: 20, color: DashboardConfig.textGrey),
          ),
          const Gap(12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: DashboardConfig.bgScaffold, shape: BoxShape.circle),
            child: const Icon(Icons.notifications_none_rounded, size: 20, color: DashboardConfig.textGrey),
          ),
          const Gap(16),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: DashboardConfig.accentBlue),
            child: const CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 20, color: DashboardConfig.primaryBlack),
            ),
          )
        ],
      ),
    );
  }
}