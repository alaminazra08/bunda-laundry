
import 'package:flutter/material.dart';
import 'user_auth.dart';

class CustomerListPage extends StatefulWidget {
  const CustomerListPage({super.key});

  @override
  State<CustomerListPage> createState() =>
      _CustomerListPageState();
}

class _CustomerListPageState
    extends State<CustomerListPage> {
  static const navy = Color(0xFF17365D);

  List<AppUser> customers = [];
  String search = '';
  bool loading = true;
  bool loadError = false;

  @override
  void initState() {
    super.initState();
    loadCustomers();
  }

  Future<void> loadCustomers() async {
    setState(() {
      loading = true;
      loadError = false;
    });

    try {
      final users = await UserAuthService.getUsers();

      if (!mounted) return;

      setState(() {
        customers = users
            .where((user) => user.role == 'Customer')
            .toList();
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loading = false;
        loadError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = customers.where((user) {
      return user.nama.toLowerCase().contains(
                search.toLowerCase(),
              ) ||
          user.username.toLowerCase().contains(
                search.toLowerCase(),
              );
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Data Pelanggan'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: loading ? null : loadCustomers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      
      floatingActionButton: FloatingActionButton.extended(
  backgroundColor: navy,
  foregroundColor: Colors.white,
  icon: const Icon(Icons.person_add),
  label: const Text('Tambah Pelanggan'),
  onPressed: () async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const UserManagementPage(),
      ),
    );

    if (!mounted) return;
    loadCustomers();
  },
),
      
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : loadError
              ? Center(
                  child: TextButton(
                    onPressed: loadCustomers,
                    child: const Text(
                      'Gagal memuat data. Coba lagi.',
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: navy,
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Akun Pelanggan',
                              style: TextStyle(
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${customers.length}',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        onChanged: (value) {
                          setState(() => search = value);
                        },
                        decoration: InputDecoration(
                          hintText: 'Cari pelanggan...',
                          prefixIcon:
                              const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  customers.isEmpty
                                      ? 'Belum ada akun pelanggan'
                                      : 'Pelanggan tidak ditemukan',
                                ),
                              )
                            : ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder:
                                    (context, index) {
                                  final customer =
                                      filtered[index];

                                  return Card(
                                    color: Colors.white,
                                    margin:
                                        const EdgeInsets.only(
                                      bottom: 12,
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: navy,
                                        child: Text(
                                          customer.nama.isNotEmpty
                                              ? customer.nama[0]
                                                  .toUpperCase()
                                              : 'C',
                                          style:
                                              const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        customer.nama,
                                        style:
                                            const TextStyle(
                                          fontWeight:
                                              FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '@${customer.username}',
                                      ),
                                      trailing: const Icon(
                                        Icons.chevron_right,
                                        color: navy,
                                      ),
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          builder: (ctx) =>
                                              AlertDialog(
                                            title: const Text(
                                              'Detail Pelanggan',
                                            ),
                                            content: Text(
                                              'Nama: ${customer.nama}\n'
                                              'Username: ${customer.username}\n'
                                              'ID: ${customer.id}\n'
                                              'Role: ${customer.role}',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(
                                                  ctx,
                                                ),
                                                child: const Text(
                                                  'Tutup',
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
