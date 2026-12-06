import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const BundaLaundryApp());
}

String rupiah(num value) {
  return NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(value);
}

String tanggal(DateTime value) {
  return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(value);
}

class PaymentEntry {
  final String id;
  final String invoice;
  final String customer;
  final String service;
  final int amount;
  final String method;
  final DateTime createdAt;

  const PaymentEntry({
    required this.id,
    required this.invoice,
    required this.customer,
    required this.service,
    required this.amount,
    required this.method,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoice': invoice,
        'customer': customer,
        'service': service,
        'amount': amount,
        'method': method,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PaymentEntry.fromJson(Map<String, dynamic> json) {
    return PaymentEntry(
      id: json['id'] as String,
      invoice: json['invoice'] as String,
      customer: json['customer'] as String,
      service: json['service'] as String,
      amount: (json['amount'] as num).toInt(),
      method: json['method'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class LaundryStore extends ChangeNotifier {
  static const String _storageKey = 'bunda_laundry_payments_v1';
  final List<PaymentEntry> _payments = [];
  bool isLoaded = false;

  List<PaymentEntry> get payments =>
      List.unmodifiable(_payments.reversed.toList());

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _payments
          ..clear()
          ..addAll(decoded.map(
            (item) => PaymentEntry.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          ));
      } catch (_) {
        // Data yang tidak valid tidak ditampilkan; transaksi baru tetap bisa dicatat.
        _payments.clear();
      }
    }
    isLoaded = true;
    notifyListeners();
  }

  Future<void> addPayment(PaymentEntry payment) async {
    _payments.add(payment);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_payments.map((item) => item.toJson()).toList()),
    );
    notifyListeners();
  }

  int get totalAll =>
      _payments.fold(0, (total, item) => total + item.amount);

  int get totalToday {
    final now = DateTime.now();
    return _payments
        .where((item) =>
            item.createdAt.year == now.year &&
            item.createdAt.month == now.month &&
            item.createdAt.day == now.day)
        .fold(0, (total, item) => total + item.amount);
  }

  int get totalThisMonth {
    final now = DateTime.now();
    return _payments
        .where((item) =>
            item.createdAt.year == now.year &&
            item.createdAt.month == now.month)
        .fold(0, (total, item) => total + item.amount);
  }

  int get countToday {
    final now = DateTime.now();
    return _payments
        .where((item) =>
            item.createdAt.year == now.year &&
            item.createdAt.month == now.month &&
            item.createdAt.day == now.day)
        .length;
  }

  int totalByMethod(String method) => _payments
      .where((item) => item.method == method)
      .fold(0, (total, item) => total + item.amount);
}

class BundaLaundryApp extends StatelessWidget {
  const BundaLaundryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bunda Laundry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF17365D),
          primary: const Color(0xFF17365D),
        ),
        fontFamily: 'Roboto',
      ),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;
  final LaundryStore store = LaundryStore();

  @override
  void initState() {
    super.initState();
    store.load();
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          body: !store.isLoaded
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(
                  index: selectedIndex,
                  children: [
                    DashboardScreen(
                      store: store,
                      onNavigate: (index) =>
                          setState(() => selectedIndex = index),
                    ),
                    PaymentScreen(store: store),
                    const SimpleScreen(
                      title: 'Pelanggan',
                      icon: Icons.people_alt_outlined,
                    ),
                    ReportScreen(store: store),
                  ],
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              setState(() => selectedIndex = index);
            },
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFFE6EDF7),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Pembayaran',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                label: 'Pelanggan',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_rounded),
                label: 'Laporan',
              ),
            ],
          ),
        );
      },
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final LaundryStore store;
  final ValueChanged<int> onNavigate;

  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigate,
  });

  static const navy = Color(0xFF17365D);
  static const muted = Color(0xFF718096);

  @override
  Widget build(BuildContext context) {
    final recent = store.payments.take(3).toList();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.local_laundry_service_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BUNDA LAUNDRY',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              color: navy,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Laundry Management System',
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const IconButton(
                        onPressed: null,
                        icon: Icon(
                          Icons.notifications_none_rounded,
                          color: navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Selamat Datang,',
                  style: TextStyle(color: muted, fontSize: 14),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Dashboard Admin',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                      .format(DateTime.now()),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: navy.withValues(alpha: 0.13),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.white70,
                            size: 19,
                          ),
                          SizedBox(width: 9),
                          Text(
                            'Pendapatan Hari Ini',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(
                        rupiah(store.totalToday),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${store.countToday} transaksi tercatat hari ini',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Ringkasan Pembayaran',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.55,
                  children: [
                    StatCard(
                      title: 'Total Transaksi',
                      value: '${store.payments.length}',
                      icon: Icons.receipt_long,
                      color: const Color(0xFF3182CE),
                    ),
                    StatCard(
                      title: 'Pendapatan Bulan Ini',
                      value: rupiah(store.totalThisMonth),
                      icon: Icons.payments_outlined,
                      color: const Color(0xFFD69E36),
                      compact: true,
                    ),
                    StatCard(
                      title: 'Pembayaran Tunai',
                      value: rupiah(store.totalByMethod('Tunai')),
                      icon: Icons.money,
                      color: const Color(0xFF38A169),
                      compact: true,
                    ),
                    StatCard(
                      title: 'Transfer',
                      value: rupiah(store.totalByMethod('Transfer')),
                      icon: Icons.account_balance,
                      color: const Color(0xFF805AD5),
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Aksi Cepat',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    const Text(
                      'Kelola laundry',
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: QuickAction(
                        icon: Icons.add_circle_outline,
                        label: 'Catat Pembayaran',
                        onTap: () => onNavigate(1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: QuickAction(
                        icon: Icons.bar_chart_rounded,
                        label: 'Lihat Laporan',
                        onTap: () => onNavigate(3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Transaksi Terbaru',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    TextButton(
                      onPressed: () => onNavigate(1),
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recent.isEmpty)
                  const EmptyCard(
                    message:
                        'Belum ada pembayaran. Catat transaksi pertama melalui menu Pembayaran.',
                  )
                else
                  ...recent.map(
                    (payment) => OrderTile(
                      name: payment.customer,
                      invoice: payment.invoice,
                      service: payment.service,
                      price: rupiah(payment.amount),
                      status: 'Lunas',
                      color: const Color(0xFF38A169),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool compact;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFEDF0F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 23),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 15 : 23,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF17365D),
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF718096),
            ),
          ),
        ],
      ),
    );
  }
}

class QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFEDF0F5)),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF17365D), size: 25),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF17365D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderTile extends StatelessWidget {
  final String name;
  final String invoice;
  final String service;
  final String price;
  final String status;
  final Color color;

  const OrderTile({
    super.key,
    required this.name,
    required this.invoice,
    required this.service,
    required this.price,
    required this.status,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF0F5)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0F8),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.local_laundry_service_outlined,
              color: Color(0xFF17365D),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF17365D),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$invoice • $service',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF718096),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentScreen extends StatelessWidget {
  final LaundryStore store;

  const PaymentScreen({super.key, required this.store});

  Future<void> _showAddPayment(BuildContext context) async {
    final payment = await showDialog<PaymentEntry>(
      context: context,
      builder: (_) => const AddPaymentDialog(),
    );

    if (payment != null) {
      await store.addPayment(payment);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pembayaran berhasil disimpan.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = store.payments;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pembayaran',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPayment(context),
        backgroundColor: const Color(0xFF17365D),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Catat Pembayaran'),
      ),
      body: items.isEmpty
          ? const EmptyCard(
              message:
                  'Belum ada transaksi pembayaran. Tekan tombol Catat Pembayaran untuk menambahkan transaksi.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 90),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17365D),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Pembayaran Tercatat',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        rupiah(store.totalAll),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${items.length} transaksi',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Riwayat Transaksi',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF17365D),
                  ),
                ),
                const SizedBox(height: 12),
                ...items.map(
                  (item) => Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                      side: const BorderSide(color: Color(0xFFEDF0F5)),
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFEAF0F8),
                        child: Icon(
                          Icons.receipt_long,
                          color: Color(0xFF17365D),
                        ),
                      ),
                      title: Text(
                        item.customer,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${item.invoice} • ${item.service}\n${tanggal(item.createdAt)} • ${item.method}',
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        rupiah(item.amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF17365D),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class AddPaymentDialog extends StatefulWidget {
  const AddPaymentDialog({super.key});

  @override
  State<AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<AddPaymentDialog> {
  final formKey = GlobalKey<FormState>();
  final customerController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  String selectedService = 'Pakaian';
  String method = 'Tunai';

  static const Map<String, int> servicePrices = {
    'Pakaian': 12000,
    'Handuk': 12000,
    'Selimut': 20000,
    'Bed Cover': 15000,
    'Sprei': 8000,
    'Gorden': 10000,
  };

  String get unit => selectedService == 'Pakaian' ? 'Kg' : 'Pcs';
  int get quantity => int.tryParse(quantityController.text.trim()) ?? 0;
  int get total => servicePrices[selectedService]! * quantity;

  @override
  void dispose() {
    customerController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final invoice = 'BL-${now.millisecondsSinceEpoch}';
    final payment = PaymentEntry(
      id: now.microsecondsSinceEpoch.toString(),
      invoice: invoice,
      customer: customerController.text.trim(),
      service: '$selectedService • $quantity $unit',
      amount: total,
      method: method,
      createdAt: now,
    );
    Navigator.pop(context, payment);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catat Pembayaran'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: customerController,
                  decoration: const InputDecoration(
                    labelText: 'Nama pelanggan',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama pelanggan wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedService,
                  decoration: const InputDecoration(
                    labelText: 'Jenis layanan',
                    prefixIcon: Icon(Icons.local_laundry_service_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: servicePrices.keys.map((service) {
                    return DropdownMenuItem(
                      value: service,
                      child: Text(service),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => selectedService = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Jumlah ($unit)',
                    hintText: 'Masukkan jumlah $unit',
                    prefixIcon: const Icon(Icons.scale_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final valueAsInt = int.tryParse(value?.trim() ?? '');
                    if (valueAsInt == null || valueAsInt <= 0) {
                      return 'Masukkan jumlah minimal 1';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Harga per $unit: ${rupiah(servicePrices[selectedService]!)}'),
                      const SizedBox(height: 6),
                      Text(
                        'Total: ${rupiah(total)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF17365D),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(
                    labelText: 'Metode pembayaran',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                    DropdownMenuItem(value: 'Transfer', child: Text('Transfer')),
                    DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => method = value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: save,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF17365D),
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}


class ReportScreen extends StatefulWidget {
  final LaundryStore store;

  const ReportScreen({super.key, required this.store});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int selectedPeriod = 0;

  static const navy = Color(0xFF17365D);
  static const muted = Color(0xFF718096);

  DateTime get startDate {
    final now = DateTime.now();

    if (selectedPeriod == 0) {
      return DateTime(now.year, now.month, now.day);
    }

    if (selectedPeriod == 1) {
      final today = DateTime(now.year, now.month, now.day);
      return today.subtract(const Duration(days: 6));
    }

    return DateTime(now.year, now.month, 1);
  }

  DateTime get endDate {
    final now = DateTime.now();

    if (selectedPeriod == 2) {
      return DateTime(now.year, now.month + 1, 1);
    }

    final today = DateTime(now.year, now.month, now.day);
    return today.add(const Duration(days: 1));
  }

  String get periodLabel {
    if (selectedPeriod == 0) return 'Hari ini';
    if (selectedPeriod == 1) return '7 hari terakhir';

    return DateFormat('MMMM yyyy', 'id_ID').format(DateTime.now());
  }

  List<PaymentEntry> get filteredPayments {
    return widget.store.payments.where((item) {
      return !item.createdAt.isBefore(startDate) &&
          item.createdAt.isBefore(endDate);
    }).toList();
  }

  int get totalIncome {
    return filteredPayments.fold(
      0,
      (total, item) => total + item.amount,
    );
  }

  List<int> get weeklyIncome {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));

      return widget.store.payments
          .where((item) =>
              item.createdAt.year == day.year &&
              item.createdAt.month == day.month &&
              item.createdAt.day == day.day)
          .fold(0, (total, item) => total + item.amount);
    });
  }

  @override
  Widget build(BuildContext context) {
    final payments = filteredPayments;
    final incomes = weeklyIncome;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'LAPORAN',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Pilihan periode laporan
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _periodButton('Hari ini', 0),
                _periodButton('7 hari', 1),
                _periodButton('Bulan ini', 2),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Ringkasan utama
          Row(
            children: [
              Expanded(
                child: _ReportMetricCard(
                  title: 'Jumlah transaksi',
                  value: '${payments.length}',
                  icon: Icons.receipt_long,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ReportMetricCard(
                  title: 'Pendapatan',
                  value: rupiah(totalIncome),
                  icon: Icons.account_balance_wallet_outlined,
                  compact: true,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Text(
            'Metode pembayaran • $periodLabel',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),

          const SizedBox(height: 12),

          _MethodRow(
            label: 'Tunai',
            value: _totalByMethod(payments, 'Tunai'),
            icon: Icons.money,
          ),
          _MethodRow(
            label: 'Transfer',
            value: _totalByMethod(payments, 'Transfer'),
            icon: Icons.account_balance,
          ),
          _MethodRow(
            label: 'QRIS',
            value: _totalByMethod(payments, 'QRIS'),
            icon: Icons.qr_code,
          ),

          const SizedBox(height: 22),

          // Grafik pendapatan
          const Text(
            'Pendapatan 7 hari terakhir',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFEDF0F5)),
            ),
            child: _WeeklyRevenueChart(values: incomes),
          ),

          const SizedBox(height: 22),

          // Rincian transaksi
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Rincian transaksi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              Text(
                periodLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: muted,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (payments.isEmpty)
            const EmptyCard(
              message: 'Belum ada transaksi pada periode ini.',
            )
          else
            ...payments.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFEDF0F5),
                  ),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFEAF0F8),
                      child: Icon(
                        Icons.receipt_long,
                        color: navy,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.invoice,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.customer} • ${item.service}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tanggal(item.createdAt),
                            style: const TextStyle(
                              fontSize: 10,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      rupiah(item.amount),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),

          const Text(
            'Laporan dihitung berdasarkan transaksi pembayaran '
            'yang tersimpan secara lokal di perangkat/browser ini.',
            style: TextStyle(
              fontSize: 11,
              color: muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  int _totalByMethod(List<PaymentEntry> items, String method) {
    return items
        .where((item) => item.method == method)
        .fold(0, (total, item) => total + item.amount);
  }

  Widget _periodButton(String label, int index) {
    final selected = selectedPeriod == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedPeriod = index),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? navy : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? navy : const Color(0xFFD8E0EA),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool compact;

  const _ReportMetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0F8),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF17365D), size: 21),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: compact ? 18 : 25,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF17365D),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF718096),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyRevenueChart extends StatelessWidget {
  final List<int> values;

  const _WeeklyRevenueChart({required this.values});

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold<int>(
      0,
      (previous, value) => value > previous ? value : previous,
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return SizedBox(
      height: 155,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(7, (index) {
          final day = today.subtract(Duration(days: 6 - index));
          final value = values[index];

          final barHeight = maxValue == 0
              ? 4.0
              : (value / maxValue) * 105.0;

          final label = DateFormat('EEEEE', 'id_ID').format(day);

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  value == 0 ? '' : rupiah(value),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 8,
                    color: Color(0xFF718096),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 19,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: index == 6
                        ? const Color(0xFF17365D)
                        : const Color(0xFF9BB4CB),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF718096),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}



class _MethodRow extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _MethodRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEDF0F5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF17365D)),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            rupiah(value),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  final String message;

  const EmptyCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(18),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF0F5)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: Color(0xFF718096),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF718096),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class SimpleScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const SimpleScreen({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 55, color: const Color(0xFF17365D)),
            const SizedBox(height: 15),
            Text(
              'Halaman $title',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Modul akan dikembangkan pada tahap berikutnya.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
