
import 'package:flutter/material.dart';

class CustomerStatusPage extends StatelessWidget {
  const CustomerStatusPage({super.key});

  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Status Cucian'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Pesanan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text('Belum ada pesanan yang terhubung.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Tahapan Proses Laundry',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),
          statusCard(
            Icons.inventory_2_outlined,
            'Diterima',
            'Cucian diterima oleh petugas.',
          ),
          statusCard(
            Icons.local_laundry_service,
            'Diproses',
            'Cucian sedang dikerjakan.',
          ),
          statusCard(
            Icons.check_circle_outline,
            'Selesai',
            'Cucian siap diambil.',
          ),
          statusCard(
            Icons.shopping_bag_outlined,
            'Diambil',
            'Cucian telah diterima pelanggan.',
          ),
        ],
      ),
    );
  }

  Widget statusCard(
    IconData icon,
    String title,
    String description,
  ) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF2FA),
          child: Icon(icon, color: navy),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        subtitle: Text(description),
      ),
    );
  }
}
