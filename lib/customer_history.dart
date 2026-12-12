import 'package:flutter/material.dart';
import 'main.dart';
import 'user_auth.dart';

class CustomerHistoryPage extends StatelessWidget {
  final LaundryStore store;
  final AppUser currentUser;
  const CustomerHistoryPage({super.key, required this.store, required this.currentUser});
  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('Riwayat Pesanan'), backgroundColor: navy, foregroundColor: Colors.white),
      body: AnimatedBuilder(animation: store, builder: (context, _) {
        final orders = store.orders.where((o) => currentUser.role == 'Customer' && currentUser.id.isNotEmpty && o.customerId == currentUser.id).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        
        return ListView(padding: const EdgeInsets.all(20), children: [
            if (orders.isEmpty) const Text('Belum ada riwayat pesanan.'),
            ...orders.map((o) => Card(child: ListTile(
              title: Text(o.invoice),
              subtitle: Text('${o.service}\n${tanggal(o.createdAt)} • ${o.status}'),
              trailing: Text(rupiah(o.total)),
              isThreeLine: true,
            ))),
        ]);
      }),
    );
  }
}

