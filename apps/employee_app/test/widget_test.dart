import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elior_employee_app/main.dart';

void main() {
  testWidgets('Employee App renders ELIOR PLATOS login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: EliorEmployeeApp()));
    await tester.pumpAndSettle();

    expect(find.text('ELIOR PLATOS'), findsOneWidget);
    expect(find.text('Employee Cafeteria Ordering'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
