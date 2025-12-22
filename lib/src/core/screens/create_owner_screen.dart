// [TIMPA FILE: lib/src/core/screens/create_owner_screen.dart]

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
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:pinput/pinput.dart';
import 'package:google_fonts/google_fonts.dart';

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
    try {
      final permissions = await _dataService.getAllPermissions();

      final Map<String, List<Permission>> grouped = {};
      for (var p in permissions) {
        if (!grouped.containsKey(p.grup)) {
          grouped[p.grup] = [];
        }
        grouped[p.grup]!.add(p);
      }

      if (mounted) {
        setState(() {
          _allPermissions = permissions;
          _groupedPermissions = grouped;
          if (widget.isNewTenantSetup) {
            _selectedPermissionIds.addAll(permissions.map((e) => e.id));
          }
          _isLoadingData = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingData = false);
      if (kDebugMode) print("Error loading permissions: $e");
    }
  }

  Future<void> _submitData() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mohon lengkapi data formulir.')),
      );
      return;
    }

    if (!widget.isNewTenantSetup && _selectedPermissionIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Pilih setidaknya satu izin akses untuk Staff.'),
            backgroundColor: Colors.orange
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    try {
      final String tenantId = widget.args.tenant.id;
      String? roleId;

      if (widget.isNewTenantSetup) {
        // [PERBAIKAN LOGIC OWNER]
        // Sesuai alur backend: RoleID dibiarkan kosong ("").
        // Backend akan mendeteksi ini dan otomatis assign Role Owner.
        Log.i('CreateOwner', 'Mode Owner: Skip fetch role, biarkan backend handle roleID otomatis.');
        roleId = "";

      } else {
        // --- LOGIC STAFF ---
        // Untuk staff, kita tetap cari/buat role sesuai input user
        final roleName = _roleNameController.text;
        final roleDesc = "Dibuat manual pada ${DateTime.now().toString()}";

        roleId = await _dataService.getOrCreateRoleId(
            tenantId,
            roleName,
            roleDesc
        );

        if (roleId != null) {
          await _dataService.assignPermissionsToRole(
              tenantId,
              roleId,
              _selectedPermissionIds.toList()
          );
        }
      }

      // Validasi: Jika roleId null (berarti gagal create role Staff), stop.
      // Jika Owner, roleId adalah "" (string kosong), jadi lolos cek ini (tidak null).
      if (roleId == null) throw Exception("Gagal mendapatkan ID Role.");

      // Buat Posisi
      final newPosisi = Posisi(
        id: '',
        namaPosisi: _namaPosisiController.text,
        deskripsi: "Posisi untuk ${_roleNameController.text}",
        tenantID: tenantId,
      );
      final createdPosisi = await _dataService.createPosisi(newPosisi);

      // Buat Objek Pengguna
      final newPengguna = Pengguna(
        nama: _namaController.text,
        pin: _pinController.text,
        roleID: roleId, // Jika Owner ini "", Backend akan handle.
        tenantID: tenantId,
        posisiID: createdPosisi?.id,
        nomorHp: _nomorHpController.text,
        role: widget.isNewTenantSetup ? 'Owner' : _roleNameController.text,
      );

      // Kirim ke Backend
      final createdPengguna = await _dataService.createPengguna(
          newPengguna,
          isInitialSetup: widget.isNewTenantSetup
      );

      if (createdPengguna == null) throw Exception("Gagal membuat Pengguna");

      if (mounted) {
        if (widget.isNewTenantSetup) {
          Navigator.of(context).pushReplacementNamed(
            '/user_dashboard',
            arguments: UserDashboardArguments(
              profile: widget.args.profile,
              tenant: widget.args.tenant,
              pengguna: createdPengguna,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Staff "${createdPengguna.nama}" berhasil ditambahkan!'), backgroundColor: Colors.green),
          );
          Navigator.of(context).pop();
        }
      }

    } catch (e) {
      if (mounted) {
        String errStr = e.toString().replaceAll("Exception:", "").trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errStr),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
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
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16),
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
    ).animate().fadeIn().slideY(begin: -0.2);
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
    ).animate().fadeIn(delay: 300.ms);
  }
}