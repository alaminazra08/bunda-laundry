import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:bunda_laundry/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('Bunda Laundry dashboard tampil',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BundaLaundryApp());

    expect(find.text('BUNDA LAUNDRY'), findsOneWidget);
    expect(find.text('Dashboard Admin'), findsOneWidget);
    expect(find.text('Ringkasan Pesanan'), findsOneWidget);
  });
}
