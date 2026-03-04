import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

import 'package:produk_coba_coba/src/keuangan/screens/keuangan_dashboard_screen.dart';

// =============================================================================
// TAB 3: AKUN KAS & BANK — Dark cards with badge
// =============================================================================
class AkunKasBankTab extends StatefulWidget {
  final String tenantID;
  const AkunKasBankTab({super.key, required this.tenantID});

  @override
  State<AkunKasBankTab> createState() => _AkunKasBankTabState();
}

class _AkunKasBankTabState extends State<AkunKasBankTab> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Enterprise Pattern: Render skeleton in frame 1, content in frame 2
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  void _showTransferDialog() {
    showDialog(
      context: context,
      builder: (context) => const _TransferDanaDialog(),
    );
  }

  void _showDeleteDialog(String akunName) async {
    final confirmed = await AppOverlayDialog.showConfirm(
      context,
      title: 'Hapus Akun Kas',
      message: 'Apakah Anda yakin ingin menghapus akun $akunName?\nTindakan ini tidak dapat dibatalkan jika akun memiliki histori transaksi.',
      confirmText: 'Hapus',
      cancelText: 'Batal',
    );
    if (confirmed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$akunName berhasil dihapus (Simulasi)')),
      );
    }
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
                  "Pindah Dana (Transfer)",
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
            ],
          ),

          const Gap(16),

          // --- CARDS GRID ---
          if (_isLoading)
            _buildSkeleton(isLargeScreen)
          else if (isLargeScreen)
            // Desktop: 2x2 grid
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _AkunCard(
                        icon: Icons.account_balance_rounded,
                        badge: "Bank",
                        badgeColor: KeuanganColors.accentGreen,
                        name: "Bank BCA (Utama)",
                        subtitle: "123-456-7890",
                        saldo: "Rp.14.450.340,00",
                        onTap: () => _showDeleteDialog("Bank BCA (Utama)"),
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: _AkunCard(
                        icon: Icons.monetization_on_outlined,
                        badge: "Tunai",
                        badgeColor: KeuanganColors.textGrey,
                        name: "Kas Kecil (Laci)",
                        subtitle: "-",
                        saldo: "Rp.5.000.000,00",
                        onTap: () => _showDeleteDialog("Kas Kecil (Laci)"),
                      ),
                    ),
                  ],
                ),
                const Gap(12),
                Row(
                  children: [
                    Expanded(
                      child: _AkunCard(
                        icon: Icons.payment_rounded,
                        badge: "Payment Gateway",
                        badgeColor: const Color(0xFF9B59B6),
                        name: "Xendit Settlement",
                        subtitle: "VA-099",
                        saldo: "Rp.14.450.340,00",
                        onTap: () => _showDeleteDialog("Xendit Settlement"),
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: _AkunCard(
                        icon: Icons.monetization_on_outlined,
                        badge: "Tunai",
                        badgeColor: KeuanganColors.textGrey,
                        name: "Kas Operasional",
                        subtitle: "-",
                        saldo: "Rp.2.500.000,00",
                        onTap: () => _showDeleteDialog("Kas Operasional"),
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
            // Mobile: stacked vertically
            Column(
              children: [
                _AkunCard(
                  icon: Icons.account_balance_rounded,
                  badge: "Bank",
                  badgeColor: KeuanganColors.accentGreen,
                  name: "Bank BCA (Utama)",
                  subtitle: "123-456-7890",
                  saldo: "Rp.14.450.340,00",
                  onTap: () => _showDeleteDialog("Bank BCA (Utama)"),
                ),
                const Gap(12),
                _AkunCard(
                  icon: Icons.monetization_on_outlined,
                  badge: "Tunai",
                  badgeColor: KeuanganColors.textGrey,
                  name: "Kas Kecil (Laci)",
                  subtitle: "-",
                  saldo: "Rp.5.000.000,00",
                  onTap: () => _showDeleteDialog("Kas Kecil (Laci)"),
                ),
                const Gap(12),
                _AkunCard(
                  icon: Icons.payment_rounded,
                  badge: "Payment Gateway",
                  badgeColor: const Color(0xFF9B59B6),
                  name: "Xendit Settlement",
                  subtitle: "VA-099",
                  saldo: "Rp.14.450.340,00",
                  onTap: () => _showDeleteDialog("Xendit Settlement"),
                ),
                const Gap(12),
                _AkunCard(
                  icon: Icons.monetization_on_outlined,
                  badge: "Tunai",
                  badgeColor: KeuanganColors.textGrey,
                  name: "Kas Operasional",
                  subtitle: "-",
                  saldo: "Rp.2.500.000,00",
                  onTap: () => _showDeleteDialog("Kas Operasional"),
                ),
              ],
            ),
        ],
      ),
    );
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
  final VoidCallback? onTap;

  const _AkunCard({
    required this.icon,
    required this.badge,
    required this.badgeColor,
    required this.name,
    required this.subtitle,
    required this.saldo,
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
            Text(
              "SALDO SAAT INI",
              style: AppTextStyles.dmSansBold.copyWith(fontSize: 10.0, color: Colors.white38,
                letterSpacing: 1),
            ),
            const Gap(4),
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
