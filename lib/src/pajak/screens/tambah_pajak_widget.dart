// [FILE: lib/src/pajak/screens/tambah_pajak_widget.dart]
// Dialog / Widget form untuk menambah atau mengedit pajak

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';

import 'package:produk_coba_coba/src/pajak/models/pajak.dart';
import 'package:produk_coba_coba/services/pajak_service.dart';
import '../../shared/widgets/app_overlay_dialog.dart';

class TambahPajakWidget extends StatefulWidget {
  final String tenantID;
  final Pajak? existing; // null = create mode, non-null = edit mode

  const TambahPajakWidget({
    super.key,
    required this.tenantID,
    this.existing,
  });

  @override
  State<TambahPajakWidget> createState() => _TambahPajakWidgetState();
}

class _TambahPajakWidgetState extends State<TambahPajakWidget> {
  final _formKey = GlobalKey<FormState>();
  final PajakService _pajakService = PajakService();

  late final TextEditingController _namaCtrl;
  late final TextEditingController _tarifCtrl;

  int _modelPerhitungan = 2;   // Default: Exclusive
  int _prioritas = 1;
  bool _tipePajak = true;  // true = Per Produk, false = Per Transaksi
  bool _statusPajak = true;
  bool _isSaving = false;

  bool get isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _namaCtrl = TextEditingController(text: p?.namaPajak ?? '');
    _tarifCtrl = TextEditingController(text: p != null ? p.tarifPajak.toStringAsFixed(p.tarifPajak.truncateToDouble() == p.tarifPajak ? 0 : 1) : '');
    if (p != null) {
      _modelPerhitungan = p.modelPerhitungan;
      _prioritas = p.prioritas;
      _tipePajak = p.tipePajak;
      _statusPajak = p.statusPajak;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _tarifCtrl.dispose();
    super.dispose();
  }

  // ─── MODEL LABELS ───
  static const _modelOptions = [
    {'value': 1, 'label': 'Inklusif', 'desc': 'Pajak sudah termasuk dalam harga'},
    {'value': 2, 'label': 'Eksklusif (Add-on)', 'desc': 'Pajak ditambahkan ke harga'},
    {'value': 3, 'label': 'Compound', 'desc': 'Pajak dari total + pajak sebelumnya'},
  ];

  static const _prioritasOptions = [
    {'value': 1, 'label': 'P1 (Duluan)'},
    {'value': 2, 'label': 'P2 (Setelah P1)'},
  ];

  static const _tipeOptions = [
    {'value': true, 'label': 'Per Produk', 'desc': 'Pajak dihitung per item produk'},
    {'value': false, 'label': 'Per Transaksi', 'desc': 'Pajak dihitung dari total transaksi'},
  ];

  // ─── SAVE ───
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // ── Auto-switch warning untuk pajak transaksi ──
    if (_tipePajak == false && _statusPajak) {
      final proceed = await AppOverlayDialog.showConfirm(
        context,
        title: 'Pajak Transaksi Baru',
        message: 'Hanya boleh 1 pajak transaksi aktif.\n\nPajak transaksi lama akan otomatis di-nonaktifkan oleh sistem.',
        confirmText: 'Lanjut',
        cancelText: 'Batal',
        confirmColor: const Color(0xFF333333),
      );
      if (!proceed) return;
    }

    setState(() => _isSaving = true);

    try {
      final pajak = Pajak(
        id: widget.existing?.id,
        tenantID: widget.tenantID,
        namaPajak: _namaCtrl.text.trim(),
        tarifPajak: double.tryParse(_tarifCtrl.text) ?? 0,
        modelPerhitungan: _modelPerhitungan,
        prioritas: _prioritas,
        tipePajak: _tipePajak,
        statusPajak: _statusPajak,
      );

      if (isEdit) {
        await _pajakService.update(pajak);
      } else {
        await _pajakService.create(pajak);
      }

      HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.of(context).pop(true); // return true = success

        // Info: jika pajak transaksi → beri tahu auto-switch
        if (_tipePajak == false && _statusPajak) {
          AppOverlayDialog.showSuccess(
            context,
            title: isEdit ? 'Pajak Diperbarui' : 'Pajak Ditambahkan',
            message: '${_namaCtrl.text.trim()} aktif.\nPajak transaksi lainnya otomatis dimatikan.',
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isEdit ? 'Pajak berhasil diperbarui' : 'Pajak baru berhasil ditambahkan'),
              backgroundColor: const Color(0xFF4CAF50),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: isEdit ? 'Gagal Update Pajak' : 'Gagal Tambah Pajak',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth > 600 ? 520.0 : screenWidth * 0.92;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: dialogWidth,
        constraints: const BoxConstraints(maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── HEADER ──
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF2D2D2D),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(
                    isEdit ? Icons.edit_rounded : Icons.add_circle_outline_rounded,
                    color: Colors.white, size: 22,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEdit ? 'Edit Pajak' : 'Tambah Pajak Baru',
                    style: AppTextStyles.dmSans18Bold.copyWith(color: Colors.white),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),

            // ── FORM BODY ──
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama Pajak
                      _buildLabel('Nama Pajak'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _namaCtrl,
                        decoration: _inputDecoration('Contoh: PPN, Service Charge, PB1'),
                        style: AppTextStyles.dmSans14,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 18),

                      // Tarif Pajak
                      _buildLabel('Tarif Pajak (%)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _tarifCtrl,
                        decoration: _inputDecoration('Contoh: 10'),
                        style: AppTextStyles.dmSans14,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Wajib diisi';
                          final val = double.tryParse(v);
                          if (val == null) return 'Masukkan angka valid';
                          if (val < 0 || val > 100) return 'Tarif harus 0-100%';
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Model Perhitungan
                      _buildLabel('Model Perhitungan'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        value: _modelPerhitungan,
                        decoration: _inputDecoration(null),
                        style: AppTextStyles.dmSans14Color,
                        items: _modelOptions.map((opt) {
                          return DropdownMenuItem<int>(
                            value: opt['value'] as int,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(opt['label'] as String, style: AppTextStyles.dmSans14w500),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _modelPerhitungan = v ?? 2),
                      ),
                      const SizedBox(height: 18),

                      // Prioritas & Tipe (side by side on wide screens)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth > 400) {
                            return Row(
                              children: [
                                Expanded(child: _buildPrioritasField()),
                                const SizedBox(width: 16),
                                Expanded(child: _buildTipeField()),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              _buildPrioritasField(),
                              const SizedBox(height: 18),
                              _buildTipeField(),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 18),

                      // Status Toggle
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: _statusPajak ? const Color(0xFFE8F5E9) : Colors.grey[100],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _statusPajak ? const Color(0xFF4CAF50).withOpacity(0.3) : Colors.grey[300]!),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _statusPajak ? Icons.check_circle_rounded : Icons.cancel_rounded,
                              color: _statusPajak ? const Color(0xFF4CAF50) : Colors.grey[500],
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Status: ${_statusPajak ? "Aktif" : "Non-Aktif"}',
                              style: AppTextStyles.dmSansW600.copyWith(fontSize: 14.0, color: _statusPajak ? const Color(0xFF2E7D32) : Colors.grey[600],
                              ),
                            ),
                            const Spacer(),
                            Switch(
                              value: _statusPajak,
                              activeColor: const Color(0xFF4CAF50),
                              onChanged: (v) => setState(() => _statusPajak = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),

            // ── FOOTER BUTTONS ──
            Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        side: BorderSide(color: Colors.grey[400]!),
                      ),
                      child: Text('Batal', style: AppTextStyles.dmSansW600Grey),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF333333),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(isEdit ? 'Simpan Perubahan' : 'Tambah Pajak', style: AppTextStyles.dmSansW600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HELPER WIDGETS ───
  Widget _buildLabel(String text) {
    return Text(text, style: AppTextStyles.dmSansW600Grey);
  }

  InputDecoration _inputDecoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.dmSans13.copyWith(color: Colors.grey[400]),
      filled: true,
      fillColor: Colors.grey[50],
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF333333), width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.red)),
    );
  }

  Widget _buildPrioritasField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Prioritas'),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          value: _prioritas,
          decoration: _inputDecoration(null),
          style: AppTextStyles.dmSans14Color,
          items: _prioritasOptions.map((opt) {
            return DropdownMenuItem<int>(
              value: opt['value'] as int,
              child: Text(opt['label'] as String, style: AppTextStyles.dmSans13),
            );
          }).toList(),
          onChanged: (v) => setState(() => _prioritas = v ?? 1),
        ),
      ],
    );
  }

  Widget _buildTipeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Tipe Pajak'),
        const SizedBox(height: 6),
        DropdownButtonFormField<bool>(
          value: _tipePajak,
          decoration: _inputDecoration(null),
          style: AppTextStyles.dmSans14Color,
          items: _tipeOptions.map((opt) {
            return DropdownMenuItem<bool>(
              value: opt['value'] as bool,
              child: Text(opt['label'] as String, style: AppTextStyles.dmSans13),
            );
          }).toList(),
          onChanged: (v) => setState(() => _tipePajak = v ?? true),
        ),
      ],
    );
  }
}
