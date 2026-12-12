import 'package:flutter/material.dart';
import 'main.dart';
import 'user_auth.dart';
import 'customer_status.dart';
import 'customer_history.dart';
import 'customer_bill.dart';

class CustomerDashboard extends StatelessWidget {
  final AppUser currentUser;
  final LaundryStore store;

  const CustomerDashboard({
    super.key,
    required this.currentUser,
    required this.store,
  });

  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('Bunda Laundry'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await UserAuthService.logout();
              if (!context.mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginPage(
                    onLoginSuccess: (user) =>
                        MainNavigation(currentUser: user),
                  ),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selamat Datang,',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  currentUser.nama,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Pantau status cucian Anda dengan mudah.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Menu Customer',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),

          // MENU STATUS CUCIAN
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.local_laundry_service,
                color: navy,
              ),
              title: const Text('Status Cucian'),
              subtitle: const Text(
                'Pantau proses laundry Anda',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CustomerStatusPage(store: store, currentUser: currentUser),
                  ),
                );
              },
            ),
          ),

          // MENU RIWAYAT PESANAN
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.history,
                color: navy,
              ),
              title: const Text('Riwayat Pesanan'),
              subtitle: const Text(
                'Lihat riwayat laundry Anda',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CustomerHistoryPage(store: store, currentUser: currentUser),
                  ),
                );
              },
            ),
          ),

          // MENU TAGIHAN
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.receipt_long,
                color: navy,
              ),
              title: const Text('Tagihan'),
              subtitle: const Text(
                'Lihat informasi pembayaran',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CustomerBillPage(store: store, currentUser: currentUser),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Terima kasih telah memilih Bunda Laundry',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
