import 'package:dim_it/app/dim_it_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Home shows title and OFF/ON', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(const DimItApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Dim It'), findsOneWidget);
      expect(find.text('OFF'), findsOneWidget);
      expect(find.text('ON'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
