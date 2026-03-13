// [TIMPA FILE: lib/src/core/screens/create_owner_screen.dart]

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/posisi.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/permission.dart';
import 'package:produk_coba_coba/services/core_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/screens/pin_lock_screen.dart';
import 'package:pinput/pinput.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // Wajib untuk baca token

class CreateOwnerArguments {
  final Akun profile;
  final Tenant tenant;
  CreateOwnerArguments({required this.profile, required this.tenant});
}

class CreateOwnerScreen extends StatefulWidget {
  final CreateOwnerArguments args;
  final bool isNewTenantSetup;

  const CreateOwnerScreen({
    super.key,
    required this.args,
    this.isNewTenantSetup = true,
  });

  @override
  State<CreateOwnerScreen> createState() => _CreateOwnerScreenState();
}

class _CreateOwnerScreenState extends State<CreateOwnerScreen> {
  final _formKey = GlobalKey<FormState>();
  final CoreService _dataService = CoreService();

  // --- CONTROLLERS ---
  final _namaController = TextEditingController();
  final _nomorHpController = TextEditingController();
  final _pinController = TextEditingController();
  final _roleNameController = TextEditingController();
  final _namaPosisiController = TextEditingController();

  // --- STATE PERMISSION ---
  String? _ownerRoleId;
  List<Permission> _allPermissions = [];
  final Set<String> _selectedPermissionIds = {};
  bool _isLoadingData = true;
  bool _isSubmitting = false;

  // --- UI STATE ---
  Map<String, List<Permission>> _groupedPermissions = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();

    if (widget.isNewTenantSetup) {
      _roleNameController.text = "Owner";
      _namaPosisiController.text = "Pemilik Toko";
    }
  }

  Future<void> _loadInitialData() async {
    if (!_isLoadingData) setState(() => _isLoadingData = true);

    try {
      // ═══════════════════════════════════════════════
      // STEP 1: Decode JWT → ambil roleID dari Akun token
      // ═══════════════════════════════════════════════
      const storage = FlutterSecureStorage();
      final token = await storage.read(key: 'access_token');

      if (token == null) {
        throw Exception('Token tidak ditemukan di storage.');
      }

      final Map<String, dynamic> payload = _decodeJwt(token);
      final tokenRoleId = payload['roleID'];

      if (tokenRoleId == null || tokenRoleId.toString().isEmpty) {
        throw Exception('Role ID hilang dari token.');
      }

      _ownerRoleId = tokenRoleId;
      Log.s('CreateOwner', 'Role ID dari Token: $_ownerRoleId');

      // ═══════════════════════════════════════════════
      // STEP 2: Fetch SEMUA permission dari backend
      // Endpoint GET /api/permission adalah PUBLIC (tanpa auth),
      // sehingga bisa dipanggil dengan Akun token saat Owner setup.
      // ═══════════════════════════════════════════════
      Log.i('CreateOwner', 'Fetching all permissions from /api/permission...');
      _allPermissions = await _dataService.getAllPermissions();

      if (_allPermissions.isEmpty) {
        Log.w('CreateOwner', 'WARNING: Backend returned 0 permissions. '
            'Pastikan seed sudah dijalankan (node seeds/permissionSeed.js)');
      } else {
        Log.s('CreateOwner', '${_allPermissions.length} permissions fetched');
      }

      // Grouping untuk UI (FilterChip per grup)
      _groupedPermissions = {};
      for (var p in _allPermissions) {
        final grup = p.grup.isNotEmpty ? p.grup : 'Umum';
        _groupedPermissions.putIfAbsent(grup, () => []).add(p);
      }

      // Owner: auto-select SEMUA permission (Super Admin)
      if (widget.isNewTenantSetup) {
        _selectedPermissionIds.addAll(_allPermissions.map((p) => p.id));
        Log.i('CreateOwner', 'Owner mode: ${_selectedPermissionIds.length} permissions auto-selected');
      }

    } catch (e, stackTrace) {
      Log.e('CreateOwner', 'Gagal memuat data awal', error: e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data: ${e.toString().replaceAll("Exception:", "").trim()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  // [TAMBAHKAN FUNGSI INI DI DALAM CLASS]
  // Fungsi manual untuk decode JWT tanpa package tambahan
  Map<String, dynamic> _decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return {};
      }

      final payload = parts[1];
      // Normalisasi Base64Url
      String normalized = base64Url.normalize(payload);
      // Decode ke String JSON
      String decoded = utf8.decode(base64Url.decode(normalized));
      // Parse ke Map
      return json.decode(decoded);
    } catch (e) {
      if (kDebugMode) print('JWT Decode Error: $e');
      return {};
    }
  }



  // --- PERBAIKAN LOGIC SUBMIT ---
  Future<void> _submitData() async {
    // 1. Validasi Form
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mohon lengkapi formulir dengan benar.')),
      );
      return;
    }

    // 2. Validasi Khusus Owner (Wajib punya Role ID yang didapat dari token/api)
    if (widget.isNewTenantSetup && _ownerRoleId == null) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal: ID Role Owner belum dimuat. Silakan refresh.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 3. Validasi Staff (Wajib pilih permission)
    if (!widget.isNewTenantSetup && _selectedPermissionIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih setidaknya satu izin akses untuk Staff.'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    try {
      final String tenantId = widget.args.tenant.id;
      String finalRoleId;

      // ═══════════════════════════════════════════════
      // Tentukan Role ID & Assign Permissions
      // ═══════════════════════════════════════════════
      if (widget.isNewTenantSetup) {
        finalRoleId = _ownerRoleId!;

        // Owner: Assign SEMUA permission ke role
        final allPermIds = _allPermissions.map((p) => p.id).toList();

        if (allPermIds.isEmpty) {
          Log.w('CreateOwner', 'WARNING: 0 permissions to assign. '
              'Owner role akan kosong — pastikan seed sudah dijalankan.');
        } else {
          Log.i('CreateOwner', 'Assigning ${allPermIds.length} permissions to Owner role: $finalRoleId');
          await _dataService.assignPermissionsToRole(tenantId, finalRoleId, allPermIds);
          Log.s('CreateOwner', 'All ${allPermIds.length} permissions assigned to Owner role');
        }
      } else {
        // Staff: Buat role baru + assign selected permissions
        final roleName = _roleNameController.text;
        final roleDesc = "Role Staff dibuat pada ${DateTime.now().toIso8601String()}";
        final createdRoleId = await _dataService.getOrCreateRoleId(tenantId, roleName, roleDesc);

        if (createdRoleId == null) throw Exception('Gagal membuat Role Staff.');

        await _dataService.assignPermissionsToRole(tenantId, createdRoleId, _selectedPermissionIds.toList());
        finalRoleId = createdRoleId;
      }

      // Buat Posisi
      final newPosisi = Posisi(
        namaPosisi: _namaPosisiController.text,
        deskripsi: widget.isNewTenantSetup ? "Pemilik Usaha" : "Staff ${_roleNameController.text}",
        tenantID: tenantId,
      );
      final createdPosisi = await _dataService.createPosisi(newPosisi);

      // Submit Pengguna ke Backend
      final newPengguna = Pengguna(
        nama: _namaController.text,
        pin: _pinController.text,
        roleID: finalRoleId,
        tenantID: tenantId,
        posisiID: createdPosisi?.id,
        nomorHp: _nomorHpController.text.isNotEmpty ? _nomorHpController.text : null,
        status: 'aktif',
        roleName: widget.isNewTenantSetup ? 'Owner' : _roleNameController.text,
      );

      final createdPenggunaResponse = await _dataService.createPengguna(
          newPengguna,
          isInitialSetup: widget.isNewTenantSetup
      );

      if (createdPenggunaResponse == null) throw Exception("Backend gagal merespon data pengguna.");

      // --- TITIK KRUSIAL: PERSIAPAN NAVIGASI ---
      if (mounted) {
        if (widget.isNewTenantSetup) {
          // ═══════════════════════════════════════════════
          // Owner Setup → Navigasi ke PIN Lock Screen
          // Owner HARUS login via PIN dulu untuk mendapat Pengguna token.
          // Setelah PIN berhasil, PinLockScreen akan:
          //   1. Fetch semua permissions
          //   2. Assign ke role Owner
          //   3. Navigasi ke Dashboard
          // ═══════════════════════════════════════════════
          final ownerPengguna = Pengguna(
              id: createdPenggunaResponse.id,
              nama: createdPenggunaResponse.nama,
              roleName: 'Owner',
              permissions: createdPenggunaResponse.permissions,
              tenantID: tenantId,
              roleID: finalRoleId,
              posisiID: createdPenggunaResponse.posisiID,
              nomorHp: createdPenggunaResponse.nomorHp,
              status: 'aktif',
          );

          Log.i('CreateOwner', '➡️ Navigasi ke PIN Lock untuk login Owner...');

          Navigator.of(context).pushReplacementNamed(
            '/pin_lock',
            arguments: PinLockArguments(
              profile: widget.args.profile,
              tenant: widget.args.tenant,
              penggunaList: [ownerPengguna],
            ),
          );
        } else {
          // Jika Staff, cukup kembali
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Staff "${createdPenggunaResponse.nama}" berhasil ditambahkan!'), backgroundColor: Colors.green),
          );
          Navigator.of(context).pop(true);
        }
      }

    } catch (e) {
      if (mounted) {
        String errStr = e.toString().replaceAll("Exception:", "").trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $errStr'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(widget.isNewTenantSetup ? "Setup Owner" : "Tambah Staff"),
        elevation: 0,
      ),
      body: _isLoadingData && !widget.isNewTenantSetup
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(theme),
              const SizedBox(height: 24),

              _buildSectionLabel("Data Pribadi"),
              _buildTextField(
                  controller: _namaController,
                  label: "Nama Lengkap",
                  icon: Icons.person_outline
              ),
              const SizedBox(height: 12),
              _buildTextField(
                  controller: _nomorHpController,
                  label: "Nomor HP (Opsional)",
                  icon: Icons.phone_iphone,
                  isNumber: true
              ),
              const SizedBox(height: 12),
              _buildPinField(theme),

              const SizedBox(height: 24),

              _buildSectionLabel("Peran & Jabatan"),
              const SizedBox(height: 8),
              Column(
                children: [
                  _buildTextField(
                      controller: _roleNameController,
                      label: "Nama Role (Hak Akses)",
                      icon: Icons.security,
                      hint: "Cth: Admin Gudang",
                      readOnly: widget.isNewTenantSetup
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                      controller: _namaPosisiController,
                      label: "Posisi / Jabatan",
                      icon: Icons.badge_outlined,
                      hint: "Cth: Kepala Shift"
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionLabel("Hak Akses Aplikasi"),
                  if (!widget.isNewTenantSetup)
                    TextButton(
                        onPressed: () {
                          setState(() {
                            if (_selectedPermissionIds.isNotEmpty) {
                              _selectedPermissionIds.clear();
                            } else {
                              _selectedPermissionIds.addAll(_allPermissions.map((e) => e.id));
                            }
                          });
                        },
                        child: Text(_selectedPermissionIds.isEmpty ? "Pilih Semua" : "Hapus Semua")
                    )
                ],
              ),

              if (widget.isNewTenantSetup)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline, color: Colors.amber, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "Sebagai Owner, Anda otomatis mendapatkan akses penuh ke semua fitur (Super Admin).",
                          style: TextStyle(fontSize: 12, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 12),

              if (_isLoadingData && widget.isNewTenantSetup)
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                _buildPermissionList(theme),

              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitData,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white))
                      : Text(
                    widget.isNewTenantSetup ? "SELESAI & MASUK" : "SIMPAN KARYAWAN",
                    style: AppTextStyles.w600_16,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildHeader(ThemeData theme) {
    bool isOwner = widget.isNewTenantSetup;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
            child: Icon(isOwner ? Icons.verified_user : Icons.person_add, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOwner ? "Setup Akun Owner" : "Tambah Akun Staff",
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  isOwner
                      ? "Akun utama dengan kendali penuh."
                      : "Buat akun untuk karyawan Anda.",
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold,
          fontSize: 12,
          color: Colors.grey[600],
          letterSpacing: 1.0
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    bool isNumber = false,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      inputFormatters: isNumber ? [FilteringTextInputFormatter.digitsOnly] : [],
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: readOnly ? Colors.grey[200] : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (v) => v!.isEmpty ? "$label tidak boleh kosong" : null,
      onChanged: (v) => setState((){}),
    );
  }

  Widget _buildPinField(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("PIN Akses (6 Digit)", style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Pinput(
          length: 6,
          controller: _pinController,
          obscureText: true,
          defaultPinTheme: PinTheme(
              width: 50, height: 50,
              decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!)
              ),
              textStyle: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)
          ),
          validator: (v) => v!.length < 6 ? "PIN harus 6 digit" : null,
        ),
      ],
    );
  }

  Widget _buildPermissionList(ThemeData theme) {
    var sortedKeys = _groupedPermissions.keys.toList();
    sortedKeys.sort((a, b) => a.compareTo(b));

    return Column(
      children: sortedKeys.map((grupName) {
        final permissions = _groupedPermissions[grupName]!;
        final selectedInGroup = permissions.where((p) => _selectedPermissionIds.contains(p.id)).length;
        final isAllSelected = selectedInGroup == permissions.length;

        Color groupColor;
        IconData groupIcon;

        switch(grupName.toLowerCase()) {
          case 'dashboard': groupColor = Colors.blue; groupIcon = Icons.dashboard; break;
          case 'inventori': groupColor = Colors.orange; groupIcon = Icons.inventory; break;
          case 'penjualan': groupColor = Colors.green; groupIcon = Icons.point_of_sale; break;
          case 'akuntansi': groupColor = Colors.purple; groupIcon = Icons.account_balance_wallet; break;
          case 'setting': groupColor = Colors.grey; groupIcon = Icons.settings; break;
          default: groupColor = theme.colorScheme.primary; groupIcon = Icons.category;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                  color: selectedInGroup > 0 ? groupColor : Colors.grey[300]!,
                  width: selectedInGroup > 0 ? 1.5 : 1
              )
          ),
          child: ExpansionTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: groupColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8)
              ),
              child: Icon(groupIcon, color: groupColor, size: 20),
            ),
            title: Text(
              grupName.toUpperCase(),
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            subtitle: Text(
              "$selectedInGroup / ${permissions.length} Akses",
              style: TextStyle(color: selectedInGroup > 0 ? groupColor : Colors.grey, fontSize: 12),
            ),
            childrenPadding: const EdgeInsets.all(16),
            children: [
              if (!widget.isNewTenantSetup)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    icon: Icon(isAllSelected ? Icons.check_box_outlined : Icons.check_box_outline_blank, size: 16),
                    label: Text(isAllSelected ? "Lepas Semua" : "Pilih Semua"),
                    style: TextButton.styleFrom(foregroundColor: groupColor, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    onPressed: () {
                      setState(() {
                        if (isAllSelected) {
                          for (var p in permissions) { _selectedPermissionIds.remove(p.id); }
                        } else {
                          for (var p in permissions) { _selectedPermissionIds.add(p.id); }
                        }
                      });
                    },
                  ),
                ),
              if (!widget.isNewTenantSetup) const Divider(height: 1),
              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: permissions.map((perm) {
                  final isSelected = _selectedPermissionIds.contains(perm.id);
                  return FilterChip(
                    label: Text(perm.nama.replaceAll('-', ' ').toUpperCase()),
                    labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[800],
                        fontSize: 11,
                        fontWeight: FontWeight.w500
                    ),
                    selected: isSelected,
                    checkmarkColor: Colors.white,
                    selectedColor: groupColor,
                    backgroundColor: Colors.grey[100],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                    onSelected: widget.isNewTenantSetup
                        ? null
                        : (bool selected) {
                      setState(() {
                        if (selected) {
                          _selectedPermissionIds.add(perm.id);
                        } else {
                          _selectedPermissionIds.remove(perm.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}