part of 'main.dart';

const orderStatuses = ['Diterima', 'Diproses', 'Selesai', 'Diambil'];
const tariffs = {'Laundry Kiloan': 5000, 'Selimut': 20000, 'Sprei Kasur': 7000};
class LaundryOrder {
  final String invoice, customer, service;
  final String? customerId;
  final double quantity;
  final int total;
  final DateTime createdAt, estimate;
  String status;
  LaundryOrder({required this.invoice, required this.customer, this.customerId, required this.service, required this.quantity, required this.total, required this.createdAt, required this.estimate, this.status = 'Diterima'});
  Map<String,dynamic> toJson() => {'invoice':invoice,'customer':customer,'customerId':customerId,'service':service,'quantity':quantity,'total':total,'createdAt':createdAt.toIso8601String(),'estimate':estimate.toIso8601String(),'status':status};
  factory LaundryOrder.fromJson(Map<String,dynamic> j) => LaundryOrder(invoice:j['invoice'] as String,customer:j['customer'] as String,customerId:j['customerId'] as String?,service:j['service'] as String,quantity:(j['quantity'] as num).toDouble(),total:j['total'] as int,createdAt:DateTime.parse(j['createdAt'] as String),estimate:DateTime.parse(j['estimate'] as String),status:j['status'] as String);
}

class OrdersScreen extends StatefulWidget {
  final LaundryStore store;
  const OrdersScreen({super.key, required this.store});
  @override State<OrdersScreen> createState() => _OrdersScreenState();
}
class _OrdersScreenState extends State<OrdersScreen> {
  String query = '', filter = 'Semua';
  @override Widget build(BuildContext context) {
    final store = widget.store;
    final orders = store.orders.where((o) => (filter == 'Semua' || o.status == filter) && '${o.invoice} ${o.customer}'.toLowerCase().contains(query.toLowerCase())).toList();
    return Scaffold(appBar: AppBar(title: const Text('Daftar Pesanan')),
      floatingActionButton: FloatingActionButton.extended(heroTag: 'newOrder', onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => NewOrderPage(store:store))); }, icon: const Icon(Icons.add), label: const Text('Pesanan Baru')),
      body: Column(children:[Padding(padding:const EdgeInsets.all(16),child:TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Cari nomor nota atau nama',border:OutlineInputBorder()))),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:['Semua',...orderStatuses].map((s)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(s),selected:filter==s,onSelected:(_)=>setState(()=>filter=s)))).toList())),
      Expanded(child:orders.isEmpty ? const Center(child:Text('Tidak ada pesanan')) : ListView.builder(padding:const EdgeInsets.fromLTRB(16,12,16,90),itemCount:orders.length,itemBuilder:(context,i){final o=orders[i];return Card(child:ListTile(title:Text('${o.invoice} • ${o.customer}'),subtitle:Text('${o.service} • ${o.quantity} ${o.service == "Selimut" ? "pcs" : "kg"}\n${o.status}'),trailing:Text(rupiah(o.total)),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>OrderDetailPage(store:store,order:o)))));}))]));
  }
}
class NewOrderPage extends StatefulWidget {
  final LaundryStore store;
  const NewOrderPage({super.key,required this.store});
  @override State<NewOrderPage> createState()=>_NewOrderPageState();
}
class _NewOrderPageState extends State<NewOrderPage> {
  final keyForm=GlobalKey<FormState>();
  final qty=TextEditingController(), dp=TextEditingController();
  List<AppUser> customers=[];
  String? customerId;
  String service='Laundry Kiloan', condition='Belum Bayar';
  DateTime estimate=DateTime.now().add(const Duration(days:2));
  bool busy=false, loading=true;
  double get quantity => double.tryParse(qty.text.replaceAll(',','.')) ?? 0;
  int get total => quantity.isFinite && quantity>0 && quantity<1000000 ? (quantity*tariffs[service]!).round():0;
  @override void initState(){super.initState();loadCustomers();}
  Future<void> loadCustomers() async {try {final users=await UserAuthService.getUsers();if(mounted)setState((){customers=users.where((u)=>u.role=='Customer').toList();loading=false;});}catch(_){if(mounted)setState(()=>loading=false);}}
  @override void dispose(){qty.dispose();dp.dispose();super.dispose();}
  Future<void> save() async {
    if(busy || !keyForm.currentState!.validate())return;
    setState(()=>busy=true);
    final now=DateTime.now(); final customer=customers.firstWhere((u)=>u.id==customerId);
    final o=LaundryOrder(invoice:'BL-${now.microsecondsSinceEpoch}',customer:customer.nama,customerId:customer.id,service:service,quantity:quantity,total:total,createdAt:now,estimate:estimate);
    final amount=condition=='Lunas'?total:condition=='DP'?int.parse(dp.text):0;
    try {await widget.store.addOrder(o); if(amount>0)await widget.store.addPayment(PaymentEntry(id:now.microsecondsSinceEpoch.toString(),invoice:o.invoice,customer:o.customer,service:o.service,amount:amount,method:'Tunai',createdAt:now));if(mounted)Navigator.pop(context);}catch(_){if(mounted){setState(()=>busy=false);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Gagal menyimpan data. Periksa daftar pesanan.')));}}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Pesanan Baru')),body:Form(key:keyForm,child:ListView(padding:const EdgeInsets.all(16),children:[
    if(loading)const LinearProgressIndicator(),
    DropdownButtonFormField<String>(value:customerId, isExpanded:true,decoration:const InputDecoration(labelText:'Pelanggan'),items:customers.map((u)=>DropdownMenuItem(value:u.id,child:Text(u.nama))).toList(),onChanged:(v)=>setState(()=>customerId=v),validator:(v)=>v==null?'Pilih pelanggan terlebih dahulu':null),
    TextButton.icon(onPressed:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>const UserManagementPage()));await loadCustomers();},icon:const Icon(Icons.person_add),label:const Text('Tambah pelanggan baru')),
    DropdownButtonFormField<String>(value:service,decoration:const InputDecoration(labelText:'Layanan'),items:tariffs.keys.map((s)=>DropdownMenuItem(value:s,child:Text('$s - ${rupiah(tariffs[s]!)}'))).toList(),onChanged:(v)=>setState(()=>service=v!)),
    TextFormField(controller:qty,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:service=='Selimut'?'Jumlah (pcs)':'Berat (kg)'),onChanged:(_)=>setState((){}),validator:(_)=>total<=0 || (service=='Selimut' && quantity!=quantity.roundToDouble())?'Masukkan berat/jumlah yang valid':null),
    ListTile(contentPadding:EdgeInsets.zero,title:const Text('Estimasi selesai'),subtitle:Text(DateFormat('dd MMM yyyy','id_ID').format(estimate)),trailing:const Icon(Icons.calendar_today),onTap:()async{final d=await showDatePicker(context:context,initialDate:estimate,firstDate:DateUtils.dateOnly(DateTime.now()),lastDate:DateTime.now().add(const Duration(days:365)));if(d!=null && mounted)setState(()=>estimate=d);}),
    Text('Total biaya: ${rupiah(total)}',style:Theme.of(context).textTheme.titleLarge),
    DropdownButtonFormField<String>(value:condition,decoration:const InputDecoration(labelText:'Pembayaran awal'),items:['Belum Bayar','DP','Lunas'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>condition=v!)),
    if(condition=='DP')TextFormField(controller:dp,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Nominal DP (Rp)'),validator:(v){final n=int.tryParse(v??'');return n==null||n<=0||n>=total?'DP harus lebih dari 0 dan kurang dari total':null;}),
    const SizedBox(height:24),FilledButton(onPressed:busy?null:save,child:const Text('Simpan Pesanan'))])));
}
class OrderDetailPage extends StatelessWidget {
  final LaundryStore store; final LaundryOrder order;
  const OrderDetailPage({super.key,required this.store,required this.order});
  Future<void> record(BuildContext context) async {
    final amount=await showDialog<int>(context:context,builder:(_)=>_PaymentAmountDialog(max:order.total-store.paid(order)));
    if(amount==null || amount<=0 || amount>order.total-store.paid(order))return;
    final now=DateTime.now();await store.addPayment(PaymentEntry(id:now.microsecondsSinceEpoch.toString(),invoice:order.invoice,customer:order.customer,service:order.service,amount:amount,method:'Tunai',createdAt:now));
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:store,builder:(context,_){final paid=store.paid(order),remaining=order.total-paid;final index=orderStatuses.indexOf(order.status);return Scaffold(appBar:AppBar(title:Text('Detail ${order.invoice}')),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text(order.customer,style:Theme.of(context).textTheme.headlineSmall),Text('${order.service} • ${order.quantity} ${order.service=="Selimut"?"pcs":"kg"}'),Text('Masuk: ${tanggal(order.createdAt)}'),Text('Estimasi: ${DateFormat("dd MMM yyyy","id_ID").format(order.estimate)}'),const Divider(),Text('Status: ${order.status}'),
    if(index>=0 && index<3)FilledButton.tonal(onPressed:()async{order.status=orderStatuses[index+1];await store.saveOrders();},child:Text('Ubah status → ${orderStatuses[index+1]}')),
    const Divider(),Text('Total: ${rupiah(order.total)}'),Text('Dibayar: ${rupiah(paid)}'),Text('Sisa tagihan: ${rupiah(remaining)}'),Text('Status pembayaran: ${paid==0?"Belum Bayar":remaining==0?"Lunas":"DP"}'),const SizedBox(height:12),if(remaining>0)FilledButton(onPressed:()=>record(context),child:const Text('Catat Pembayaran')),
    const Divider(),const Text('Riwayat pembayaran'),...store.payments.where((p)=>p.invoice==order.invoice).map((p)=>ListTile(title:Text(rupiah(p.amount)),subtitle:Text(tanggal(p.createdAt))))]));});
}
class _PaymentAmountDialog extends StatefulWidget {
  final int max; const _PaymentAmountDialog({required this.max});
  @override State<_PaymentAmountDialog> createState()=>_PaymentAmountDialogState();
}
class _PaymentAmountDialogState extends State<_PaymentAmountDialog>{
  final form=GlobalKey<FormState>();final amount=TextEditingController();
  @override void dispose(){amount.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AlertDialog(title:const Text('Catat Pembayaran'),content:Form(key:form,child:TextFormField(controller:amount,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:'Maksimal ${rupiah(widget.max)}'),validator:(v){final n=int.tryParse(v??'');return n==null||n<=0||n>widget.max?'Nominal tidak valid':null;})),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),FilledButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(context,int.parse(amount.text));},child:const Text('Simpan'))]);
}
