import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';

import 'package:produk_coba_coba/src/keuangan/screens/keuangan_dashboard_screen.dart';

// =============================================================================
// TAB 1: RINGKASAN LABA RUGI — Hanya chart saja
// =============================================================================
class RingkasanLabaRugiTab extends StatefulWidget {
  final String tenantID;
  const RingkasanLabaRugiTab({super.key, required this.tenantID});

  @override
  State<RingkasanLabaRugiTab> createState() => _RingkasanLabaRugiTabState();
}

class _RingkasanLabaRugiTabState extends State<RingkasanLabaRugiTab> {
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _RingkasanLabaRugiSkeleton();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [KeuanganColors.cardDark, KeuanganColors.cardDarker],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Chart Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: KeuanganColors.accentGreen.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.mark_email_read_rounded, color: KeuanganColors.accentGreen, size: 18),
                ),
                const Gap(12),
                Expanded(
                  child: Text(
                    "Arus Kas & Laba Bersih",
                    style: AppTextStyles.dmSansBold.copyWith(fontSize: 16.0, color: Colors.white),
                  ),
                ),
              ],
            ),

            const Gap(4),
            Text(
              "30 Hari Terakhir",
              style: AppTextStyles.dmSans12w600.copyWith(color: Colors.white38, fontWeight: FontWeight.w400),
            ),

            const Gap(12),

            // Value + Percentage
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    "Rp 14.532.000,00",
                    style: AppTextStyles.dmSansBold.copyWith(fontSize: 24.0, color: Colors.white,
                      letterSpacing: -1),
                  ),
                ),
                const Gap(12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: KeuanganColors.accentGreen.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.trending_up_rounded, size: 14, color: KeuanganColors.accentGreen),
                      const Gap(4),
                      Text(
                        "22.41%",
                        style: AppTextStyles.dmSansBold.copyWith(fontSize: 13.0, color: KeuanganColors.accentGreen),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Gap(28),

            // --- CHART ---
            SizedBox(
              height: 200,
              child: CustomPaint(
                painter: _LineChartPainter(),
                size: Size.infinite,
              ),
            ),

            const Gap(12),

            // X-Axis Labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(12, (i) {
                return Flexible(
                  child: Text(
                    '${i + 12}',
                    style: AppTextStyles.dmSans11Grey.copyWith(color: Colors.white38),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// SKELETON LOADING
// =============================================================================
class _RingkasanLabaRugiSkeleton extends StatelessWidget {
  const _RingkasanLabaRugiSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Skeleton
              Row(
                children: [
                  Container(width: 34, height: 34, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10))),
                  const Gap(12),
                  Container(width: 150, height: 20, color: Colors.white),
                ],
              ),
              const Gap(4),
              Container(width: 100, height: 14, color: Colors.white),
              const Gap(12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(width: 200, height: 32, color: Colors.white),
                  const Gap(12),
                  Container(width: 60, height: 24, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
                ],
              ),
              const Gap(28),
              // Chart Skeleton
              Container(height: 200, width: double.infinity, color: Colors.white),
              const Gap(12),
              // X-Axis Skeleton
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(12, (index) => Container(width: 15, height: 14, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// CUSTOM PAINTER: Line Chart
// =============================================================================
class _LineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dataPoints = [
      0.15, 0.25, 0.10, 0.30, 0.22, 0.45, 0.35,
      0.55, 0.70, 0.65, 0.80, 0.72, 0.85, 0.90,
      0.75, 0.82, 0.78, 0.88, 0.92, 0.85, 0.95,
    ];

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (dataPoints.length - 1);
    final points = <Offset>[];

    for (int i = 0; i < dataPoints.length; i++) {
      final x = i * stepX;
      final y = size.height - (dataPoints[i] * size.height);
      points.add(Offset(x, y));
    }

    path.moveTo(points.first.dx, points.first.dy);
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      final controlX = (current.dx + next.dx) / 2;
      path.cubicTo(controlX, current.dy, controlX, next.dy, next.dx, next.dy);
      fillPath.cubicTo(controlX, current.dy, controlX, next.dy, next.dx, next.dy);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1;
    for (int i = 1; i < 5; i++) {
      final y = size.height * (i / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.drawPath(fillPath, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF05CD99).withOpacity(0.3),
          const Color(0xFF05CD99).withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)));

    canvas.drawPath(path, Paint()
      ..color = const Color(0xFF05CD99)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);

    final lastPoint = points.last;
    canvas.drawCircle(lastPoint, 6, Paint()..color = const Color(0xFF05CD99).withOpacity(0.3));
    canvas.drawCircle(lastPoint, 3, Paint()..color = const Color(0xFF05CD99));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
