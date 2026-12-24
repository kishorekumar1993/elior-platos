import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elior_vendor_app/main.dart';

void main() {
  testWidgets('Vendor App renders ELIOR PLATOS Vendor login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: EliorVendorApp()));
    await tester.pumpAndSettle();

    expect(find.text('ELIOR PLATOS'), findsOneWidget);
    expect(find.text('Vendor Kitchen & Order Portal'), findsOneWidget);
    expect(find.text('Sign In to Kitchen'), findsOneWidget);
  });
}
