import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dfw_mobile/core/app_state.dart';
import 'package:dfw_mobile/core/env_config.dart';
import 'package:dfw_mobile/main.dart';

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    throw const SocketException('Network disabled in widget tests');
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = _TestHttpOverrides();
    await EnvConfig.load();
  });

  testWidgets('DFW app shows onboarding on first launch and routes guest to buyer tabs', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();

    await tester.pumpWidget(DfwApp(state: state, skipSplash: true));
    await tester.pump();

    expect(find.text('تخطي'), findsOneWidget);

    await state.markOnboardingSeen();
    await tester.pump();
    expect(find.text('دخول المشترين التجاريين'), findsOneWidget);

    await state.enterGuestMode();
    await tester.pump();

    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المصانع'), findsOneWidget);
    expect(find.text('الكتالوجات'), findsOneWidget);
    expect(find.text('السلة'), findsOneWidget);
    expect(find.text('الحساب'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('DFW app routes vendor user to Factory Dashboard shell', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'dfw_onboarding_seen': true,
      'dfw_auth_token': 'demo-token',
      'dfw_auth_user': '{"id":1,"name":"Factory Owner","role":"vendor","roles":["vendor"],"vendor":{"id":7,"name":{"ar":"أتلييه النيل","en":"Nile Atelier"},"is_demo":true}}',
    });
    final state = AppState();
    await state.load();

    await tester.pumpWidget(DfwApp(state: state, skipSplash: true));
    await tester.pump();

    expect(find.text('لوحة تحكم المصنع'), findsOneWidget);
    expect(find.text('اللوحة'), findsOneWidget);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('المنتجات'), findsOneWidget);
    expect(find.text('الكتالوجات'), findsOneWidget);
    expect(find.text('المصنع'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('DFW app shows animated letter-by-letter splash screen on startup', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();

    await tester.pumpWidget(DfwApp(state: state));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('DIGITAL FASHION WORLD'), findsOneWidget);
    expect(find.text('دخول عالم DFW'), findsNothing);
    expect(find.text('إعادة عرض الحركة'), findsNothing);

    await tester.pump(const Duration(milliseconds: 8100));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('تخطي'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
