import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:glowly_mobile/main.dart';
void main() {
 testWidgets('Glowly opens login', (tester) async {
   SharedPreferences.setMockInitialValues({});
   await tester.pumpWidget(const GlowlyApp());
   await tester.pumpAndSettle();
   expect(find.text('Glowly'), findsOneWidget);
   expect(find.text('Sign in'), findsOneWidget);
 });
}
