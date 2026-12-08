import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/app/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MathMashApp renders WelcomeScreen', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MathMashApp());
    await tester.pumpAndSettle();

    expect(find.text('MATH\nMASH'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);
  });
}
