import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUser {
  final String id;
  final String nama;
  final String username;
  final String password;
  final String role; // 'Admin/Kasir', 'owner', atau 'Customer'

  AppUser({
    required this.id,
    required this.nama,
    required this.username,
    required this.password,
    required this.role,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] ?? '',
      nama: map['nama'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      role: map['role'] ?? 'Admin/Kasir',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'username': username,
      'password': password,
      'role': role,
    };
  }
}

class UserAuthService {
  static const String _usersKey = 'bunda_laundry_users_v1';
  static const String _sessionKey = 'bunda_laundry_current_user';

  /// Mengambil daftar user (otomatis membuat akun default 'admin' jika kosong)
  static Future<List<AppUser>> getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);

    if (raw == null || raw.isEmpty) {
      final defaultUsers = [
        AppUser(
          id: 'USR-001',
          nama: 'Admin Kasir',
          username: 'admin',
          password: '123',
          role: 'Admin/Kasir',
        ),
        AppUser(
          id: 'USR-002',
          nama: 'owner Bunda Laundry',
          username: 'owner',
          password: '123',
          role: 'owner',
        ),
      ];
      await saveUsers(defaultUsers);
      return defaultUsers;
    }

    final List decoded = jsonDecode(raw);
    return decoded.map((e) => AppUser.fromMap(e)).toList();
  }

  static Future<void> saveUsers(List<AppUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(users.map((u) => u.toMap()).toList());
    await prefs.setString(_usersKey, encoded);
  }

  static Future<AppUser?> login(String username, String password) async {
    final users = await getUsers();
    try {
      final user = users.firstWhere(
        (u) =>
            u.username.toLowerCase() == username.trim().toLowerCase() &&
            u.password == password,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(user.toMap()));
      return user;
    } catch (_) {
      return null;
    }
  }

  static Future<AppUser?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null) return null;
    return AppUser.fromMap(jsonDecode(raw));
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}

/// ================= HALAMAN LOGIN =================
class LoginPage extends StatefulWidget {
  final Widget Function(AppUser user) onLoginSuccess;

  const LoginPage({super.key, required this.onLoginSuccess});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  static const Color primaryNavy = Color(0xFF17365D);
  static const Color softBlue = Color(0xFFEAF2FA);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final user = await UserAuthService.login(
      _usernameCtrl.text,
      _passwordCtrl.text,
    );

    setState(() => _loading = false);
    if (!mounted) return;

    if (user != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => widget.onLoginSuccess(user)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Username atau password salah'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softBlue,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_laundry_service,
                        size: 64,
                        color: primaryNavy,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Bunda Laundry',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: primaryNavy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Masuk untuk mengelola dan memantau cucian',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _usernameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Username',
                          prefixIcon: const Icon(Icons.person_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Username wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Password wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryNavy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Masuk',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Akun uji: admin / 123 atau owner / 123',
                        style: TextStyle(fontSize: 12, color: Colors.black45),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ================= HALAMAN KELOLA USER =================
class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  static const Color primaryNavy = Color(0xFF17365D);
  static const Color softBlue = Color(0xFFEAF2FA);

  List<AppUser> _users = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await UserAuthService.getUsers();
    setState(() => _users = data);
  }

  void _showForm({AppUser? existing}) {
    final formKey = GlobalKey<FormState>();
    final namaCtrl = TextEditingController(text: existing?.nama ?? '');
    final userCtrl = TextEditingController(text: existing?.username ?? '');
    final passCtrl = TextEditingController(text: existing?.password ?? '');
    String role = existing?.role ?? 'Admin/Kasir';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah User' : 'Ubah User'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: userCtrl,
                  decoration: const InputDecoration(labelText: 'Username'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Username wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'Peran'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Admin/Kasir',
                      child: Text('Admin/Kasir'),
                    ),
                    DropdownMenuItem(value: 'owner', child: Text('Owner')),
                    DropdownMenuItem(
                      value: 'Customer',
                      child: Text('Customer'),
                    ),
                  ],
                  onChanged: existing?.id == 'USR-001' ||
                        existing?.id == 'USR-002'
                    ? null
                    : (v) {
                        if (v != null) role = v;
                      },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryNavy),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              final isDuplicate = _users.any(
                (u) =>
                    u.username.toLowerCase() ==
                        userCtrl.text.trim().toLowerCase() &&
                    u.id != existing?.id,
              );

              if (isDuplicate) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Username sudah dipakai')),
                );
                return;
              }

              final updatedList = List<AppUser>.from(_users);
              if (existing == null) {
                updatedList.add(
                  AppUser(
                    id: 'USR-${DateTime.now().millisecondsSinceEpoch}',
                    nama: namaCtrl.text.trim(),
                    username: userCtrl.text.trim(),
                    password: passCtrl.text,
                    role: role,
                  ),
                );
              } else {
                final idx = updatedList.indexWhere((u) => u.id == existing.id);
                if (idx != -1) {
                  updatedList[idx] = AppUser(
                    id: existing.id,
                    nama: namaCtrl.text.trim(),
                    username: userCtrl.text.trim(),
                    password: passCtrl.text,
                    role: role,
                  );
                }
              }

              await UserAuthService.saveUsers(updatedList);
              if (mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(AppUser user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus User'),
        content: Text('Yakin menghapus pengguna "${user.nama}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final updated = _users.where((u) => u.id != user.id).toList();
              await UserAuthService.saveUsers(updated);
              if (mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: softBlue,
      appBar: AppBar(
        backgroundColor: primaryNavy,
        foregroundColor: Colors.white,
        title: const Text('Kelola Pengguna'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _users.length,
        itemBuilder: (context, index) {
          final u = _users[index];
          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: primaryNavy,
                child: Text(
                  u.nama.isNotEmpty ? u.nama[0].toUpperCase() : 'U',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(
                u.nama,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryNavy,
                ),
              ),
              subtitle: Text('@${u.username} • ${u.role}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: primaryNavy),
                    onPressed: () => _showForm(existing: u),
                  ),
                  if (u.id != 'USR-001' && u.id != 'USR-002')
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _confirmDelete(u),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primaryNavy,
        foregroundColor: Colors.white,
        onPressed: () => _showForm(),
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah User'),
      ),
    );
  }
}
