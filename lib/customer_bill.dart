
import 'package:flutter/material.dart';

class CustomerBillPage extends StatelessWidget {
  const CustomerBillPage({super.key});

  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Tagihan'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sisa Tagihan',
                  style: TextStyle(color: Colors.white70),
                ),
                SizedBox(height: 10),
                Text(
                  '-',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Ringkasan Pembayaran',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),
          billCard(
            Icons.receipt_long,
            'Total Tagihan',
            '-',
          ),
          billCard(
            Icons.payments_outlined,
            'Sudah Dibayar',
            '-',
          ),
          billCard(
            Icons.account_balance_wallet_outlined,
            'Sisa Pembayaran',
            '-',
          ),
          billCard(
            Icons.info_outline,
            'Status Pembayaran',
            'Belum tersedia',
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Data tagihan belum terhubung.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget billCard(
    IconData icon,
    String title,
    String value,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: navy),
        title: Text(title),
        trailing: Text(
          value,
          style: const TextStyle(
            color: navy,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
