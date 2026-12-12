import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'customer_list.dart';

import 'user_auth.dart';
import 'customer_dashboard.dart';

part 'orders.dart';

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
  final List<LaundryOrder> _orders = [];
  List<LaundryOrder> get orders => List.unmodifiable(_orders.reversed);
  int paid(LaundryOrder order) => _payments.where((p) => p.invoice == order.invoice).fold(0, (sum, p) => sum + p.amount);
  Future<void> saveOrders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("bunda_orders_v1", jsonEncode(_orders.map((o) => o.toJson()).toList()));
    notifyListeners();
  }
  Future<void> addOrder(LaundryOrder order) async { _orders.add(order); await saveOrders(); }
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
          ..addAll(
            decoded.map(
              (item) =>
                  PaymentEntry.fromJson(Map<String, dynamic>.from(item as Map)),
            ),
          );
      } catch (_) {
        // Data yang tidak valid tidak ditampilkan; transaksi baru tetap bisa dicatat.
        _payments.clear();
      }
    }
    final orderRaw = prefs.getString('bunda_orders_v1');
    if (orderRaw != null) {
      _orders.addAll((jsonDecode(orderRaw) as List).map((e) => LaundryOrder.fromJson(Map<String,dynamic>.from(e as Map))));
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

  int get totalAll => _payments.fold(0, (total, item) => total + item.amount);

  int get totalToday {
    final now = DateTime.now();
    return _payments
        .where(
          (item) =>
              item.createdAt.year == now.year &&
              item.createdAt.month == now.month &&
              item.createdAt.day == now.day,
        )
        .fold(0, (total, item) => total + item.amount);
  }

  int get totalThisMonth {
    final now = DateTime.now();
    return _payments
        .where(
          (item) =>
              item.createdAt.year == now.year &&
              item.createdAt.month == now.month,
        )
        .fold(0, (total, item) => total + item.amount);
  }

  int get countToday => _orders.where((o) => DateUtils.isSameDay(o.createdAt, DateTime.now())).length;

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
      home: LoginPage(
        onLoginSuccess: (user) => MainNavigation(currentUser: user),
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  final AppUser currentUser;

  const MainNavigation({super.key, required this.currentUser});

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

  bool get _isAdmin => widget.currentUser.role == 'Admin/Kasir';

  @override
  Widget build(BuildContext context) {
    if (widget.currentUser.role == 'Customer') {
  return CustomerDashboard(
    store: store,
    currentUser: widget.currentUser,
  );
}

    final List<Widget> screens = _isAdmin
        ? [
            DashboardScreen(
              store: store,
              currentUser: widget.currentUser,
              onNavigate: (index) => setState(() => selectedIndex = index),
            ),
            OrdersScreen(store: store),
             const CustomerListPage(),
            
            ReportScreen(store: store),
          ]
        : [
            DashboardScreen(
              store: store,
              currentUser: widget.currentUser,
              onNavigate: (index) {
                // Owner hanya punya indeks 0 (Dashboard) & 1 (Laporan)
                if (index == 3) {
                  setState(() => selectedIndex = 1);
                }
              },
            ),
            ReportScreen(store: store),
          ];

    final List<NavigationDestination> destinations = _isAdmin
        ? const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'Pesanan',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Pelanggan',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Laporan',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Laporan',
            ),
          ];

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          body: !store.isLoaded
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(index: selectedIndex, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              setState(() => selectedIndex = index);
            },
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFFE6EDF7),
            destinations: destinations,
          ),
        );
      },
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final LaundryStore store;
  final AppUser currentUser;
  final ValueChanged<int> onNavigate;

  const DashboardScreen({
    super.key,
    required this.store,
    required this.currentUser,
    required this.onNavigate,
  });

  static const navy = Color(0xFF17365D);
  static const muted = Color(0xFF718096);

  @override
  Widget build(BuildContext context) {
    final recent = store.orders.take(3).toList();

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'BUNDA LAUNDRY',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${currentUser.nama} â€¢ ${currentUser.role}',
                            style: const TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ),
                    ),
                    if (currentUser.role == 'Admin/Kasir') ...[
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: IconButton(
                          tooltip: 'Kelola Pengguna',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const UserManagementPage(),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.manage_accounts_rounded,
                            color: navy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: IconButton(
                        tooltip: 'Keluar (Logout)',
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Konfirmasi Logout'),
                              content: const Text(
                                'Yakin ingin keluar dari akun ini?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Batal'),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: navy,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Keluar'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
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
                          }
                        },
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.redAccent,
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
                Text(
                    currentUser.role == 'owner'
                        ? 'Dashboard Owner'
                        : 'Dashboard Admin',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                const SizedBox(height: 5),
                Text(
                  DateFormat(
                    'EEEE, dd MMMM yyyy',
                    'id_ID',
                  ).format(DateTime.now()),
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
                          '${store.countToday} pesanan tercatat hari ini',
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
                  'Ringkasan Pesanan',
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
                      title: 'Total Pesanan',
                      value: '${store.orders.length}',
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
                      title: 'Pesanan Aktif',
                      value: '${store.orders.where((o) => o.status == "Diterima" || o.status == "Diproses").length}',
                      icon: Icons.money,
                      color: const Color(0xFF38A169),
                      compact: true,
                    ),
                    StatCard(
                      title: 'Pesanan Selesai',
                      value: '${store.orders.where((o) => o.status == "Selesai" || o.status == "Diambil").length}',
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
                        label: 'Daftar Pesanan',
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
                      'Pesanan Terbaru',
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
                    message: 'Belum ada pesanan. Tambahkan melalui menu Pesanan.',
                  )
                else
                  ...recent.map(
                    (payment) => OrderTile(
                      name: payment.customer,
                      invoice: payment.invoice,
                      service: payment.service,
                      price: rupiah(payment.total),
                      status: payment.status,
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
            style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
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
                  '$invoice â€¢ $service',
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

class ReportScreen extends StatefulWidget {
  final LaundryStore store;
  const ReportScreen({super.key, required this.store});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String period = 'Hari Ini';
  static const navy = Color(0xFF17365D);

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final start = period == 'Minggu Ini'
        ? today.subtract(Duration(days: today.weekday - 1))
        : period == 'Bulan Ini'
            ? DateTime(today.year, today.month)
            : today;
    final end = period == 'Minggu Ini'
        ? DateTime(start.year, start.month, start.day + 7)
        : period == 'Bulan Ini'
            ? DateTime(today.year, today.month + 1)
            : DateTime(today.year, today.month, today.day + 1);
    bool inPeriod(DateTime date) => !date.isBefore(start) && date.isBefore(end);
    final orders = widget.store.orders.where((o) => inPeriod(o.createdAt)).toList();
    final payments = widget.store.payments.where((p) => inPeriod(p.createdAt)).toList();
    final revenue = payments.fold<int>(0, (sum, p) => sum + p.amount);
    final orderValue = orders.fold<int>(0, (sum, o) => sum + o.total);

    return Scaffold(
      backgroundColor: const Color(0xFFEAF2FA),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Laporan', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Ringkasan transaksi', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: ['Hari Ini', 'Minggu Ini', 'Bulan Ini'].map((label) => ChoiceChip(
              label: Text(label),
              selected: period == label,
              selectedColor: navy,
              labelStyle: TextStyle(color: period == label ? Colors.white : navy),
              showCheckmark: false,
              onSelected: (_) => setState(() => period = label),
            )).toList(),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _summary('Jumlah pesanan', '${orders.length}')),
            const SizedBox(width: 8),
            Expanded(child: _summary('Total pendapatan', rupiah(revenue))),
          ]),
          const SizedBox(height: 16),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rincian transaksi', style: TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (orders.isEmpty) const Text('Belum ada pesanan pada periode ini.'),
                  ...orders.map((o) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${o.invoice} - ${o.customer}'),
                    subtitle: Text('${o.service} â€¢ ${o.status}'),
                    trailing: Text(rupiah(o.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                  )),
                  const Divider(),
                  Row(children: [const Expanded(child: Text('Total nilai pesanan')), Text(rupiah(orderValue), style: const TextStyle(fontWeight: FontWeight.bold))]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(color: Colors.white, child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Rincian pembayaran diterima', style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
              if (payments.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Belum ada pembayaran pada periode ini.')),
              ...payments.map((p) => ListTile(contentPadding: EdgeInsets.zero, title: Text('${p.invoice} - ${p.customer}'), subtitle: Text(tanggal(p.createdAt)), trailing: Text(rupiah(p.amount)))),
            ]),
          )),
          const SizedBox(height: 8),
          const Text('Jumlah pesanan berdasarkan tanggal masuk. Pendapatan berdasarkan pembayaran yang diterima pada periode terpilih, termasuk DP dan pelunasan.', style: TextStyle(fontSize: 12, color: navy)),
        ],
      ),
    );
  }

  Widget _summary(String label, String value) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: navy)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
      ]),
    ),
  );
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
            style: const TextStyle(color: Color(0xFF718096), height: 1.5),
          ),
        ],
      ),
    );
  }
}

class SimpleScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const SimpleScreen({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: Text(title), backgroundColor: Colors.white),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 55, color: const Color(0xFF17365D)),
            const SizedBox(height: 15),
            Text(
              'Halaman $title',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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

