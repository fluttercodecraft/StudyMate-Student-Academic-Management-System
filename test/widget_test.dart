import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/main.dart';
import 'package:study_mate/features/splash/splash_screen.dart';

void main() {
  // Initialize the test binding before registering plugin mocks or creating
  // Supabase Auth's local storage. setUpAll runs before the first testWidget.
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Supabase Auth uses SharedPreferences for local session storage.
    // Provide the plugin's in-memory implementation in widget tests.
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable-key',
    );
  });

  testWidgets(
    'StudyMate App full launch and splash navigation test',
    (WidgetTester tester) async {
      await tester.pumpWidget(const StudyMateApp());

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('Your Academic Companion'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Welcome back! 👋'), findsOneWidget);
    },
  );
}
