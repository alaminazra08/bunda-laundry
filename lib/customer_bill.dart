import 'package:flutter/material.dart';
import 'main.dart';
import 'user_auth.dart';

class CustomerBillPage extends StatelessWidget {
  final LaundryStore store;
  final AppUser currentUser;
  const CustomerBillPage({super.key, required this.store, required this.currentUser});
  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('Tagihan'), backgroundColor: navy, foregroundColor: Colors.white),
      body: AnimatedBuilder(animation: store, builder: (context, _) {
        final orders = store.orders.where((o) => currentUser.role == 'Customer' && currentUser.id.isNotEmpty && o.customerId == currentUser.id).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final total = orders.fold<int>(0, (sum, o) => sum + o.total);
        final paid = orders.fold<int>(0, (sum, o) => sum + store.paid(o));
        return ListView(padding: const EdgeInsets.all(20), children: [
            Card(color: navy, child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Sisa Tagihan', style: TextStyle(color: Colors.white70)),
              Text(rupiah(total - paid), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
            ]))),
            const SizedBox(height: 16),
            ListTile(title: const Text('Total Tagihan'), trailing: Text(rupiah(total))),
            ListTile(title: const Text('Sudah Dibayar'), trailing: Text(rupiah(paid))),
            if (orders.isEmpty) const Text('Belum ada tagihan.'),
            ...orders.map((o) => Card(child: ListTile(
              title: Text(o.invoice),
              subtitle: Text('Total: ${rupiah(o.total)}\nDibayar: ${rupiah(store.paid(o))}\n${store.paid(o) >= o.total ? "Lunas" : store.paid(o) == 0 ? "Belum Bayar" : "DP"}'),
              trailing: Text(rupiah(o.total - store.paid(o))),
            ))),
        ]);
      }),
    );
  }
}

