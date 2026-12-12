import 'package:flutter/material.dart';
import 'main.dart';
import 'user_auth.dart';

class CustomerStatusPage extends StatelessWidget {
  final LaundryStore store;
  final AppUser currentUser;
  const CustomerStatusPage({super.key, required this.store, required this.currentUser});
  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('Status Cucian'), backgroundColor: navy, foregroundColor: Colors.white),
      body: AnimatedBuilder(animation: store, builder: (context, _) {
        final orders = store.orders.where((o) => currentUser.role == 'Customer' && currentUser.id.isNotEmpty && o.customerId == currentUser.id).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        
        return ListView(padding: const EdgeInsets.all(20), children: [
            if (orders.isEmpty) const Text('Belum ada pesanan yang terhubung.'),
            ...orders.map((o) => Card(child: ListTile(
              leading: const Icon(Icons.local_laundry_service, color: navy),
              title: Text(o.invoice),
              subtitle: Text('${o.service}\nEstimasi: ${tanggal(o.estimate)}'),
              trailing: Text(o.status, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
              isThreeLine: true,
            ))),
            const SizedBox(height: 20),
            const Text('Tahapan Proses Laundry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: navy)),
            ...const ['Diterima', 'Diproses', 'Selesai', 'Diambil'].map((s) => Card(child: ListTile(title: Text(s), leading: const Icon(Icons.check_circle_outline, color: navy)))),
        ]);
      }),
    );
  }
}

