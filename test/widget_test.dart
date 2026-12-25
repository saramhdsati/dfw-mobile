import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dfw_mobile/core/api_client.dart';
import 'package:dfw_mobile/core/app_state.dart';
import 'package:dfw_mobile/core/env_config.dart';
import 'package:dfw_mobile/core/models.dart';
import 'package:dfw_mobile/main.dart';
import 'package:dfw_mobile/screens/account_screen.dart';
import 'package:dfw_mobile/screens/account_subscreens.dart';
import 'package:dfw_mobile/screens/auth_screens.dart';
import 'package:dfw_mobile/screens/home_screen.dart';
import 'package:dfw_mobile/screens/onboarding_screen.dart';
import 'package:dfw_mobile/screens/vendor_dashboard_screens.dart';
import 'package:dfw_mobile/screens/vendor_subscreens.dart';
import 'package:dfw_mobile/widgets/shared_widgets.dart';

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    throw const SocketException('Network disabled in widget tests');
  }
}

class _FakeDfwApi extends DfwApiClient {
  TicketModel ticketToReturn;
  final List<String> sentMessages = [];
  int getTicketCalls = 0;

  _FakeDfwApi(super.state, {required this.ticketToReturn});

  @override
  Future<TicketModel> getTicket(int id) async {
    getTicketCalls++;
    return ticketToReturn;
  }

  @override
  Future<TicketMessageModel> addTicketMessage(int ticketId, String message) async {
    sentMessages.add(message);
    return TicketMessageModel(
      id: 99,
      ticketId: ticketId,
      senderType: 'user',
      senderName: 'Buyer',
      message: message,
      createdAt: '2026-12-25',
    );
  }

  @override
  Future<List<CategoryModel>> getCategoriesTree() async => [
        const CategoryModel(
          id: 1,
          rawName: {'en': 'Eveningwear', 'ar': 'فساتين سهرة'},
          children: [
            CategoryModel(id: 11, rawName: {'en': 'Silk Gowns', 'ar': 'فساتين حرير'}),
          ],
        ),
      ];

  @override
  Future<List<BranchModel>> getVendorBranches() async => [
        const BranchModel(id: 10, vendorId: 1, rawName: {'en': 'Main Factory', 'ar': 'المصنع الرئيسي'}, address: 'Cairo'),
      ];

  int getVendorDashboardCalls = 0;

  @override
  Future<VendorDashboardModel> getVendorDashboard() async {
    getVendorDashboardCalls++;
    return VendorDashboardModel.fromJson({
      'stats': {'total_products': 2, 'active_products': 2, 'today_orders': 1, 'month_orders': 4},
      'recent_orders': [],
    });
  }

  final List<String?> sliderPlacementsRequested = [];
  final List<int?> productCategoryIdsRequested = [];

  @override
  Future<List<SliderModel>> getSliders({String? placement}) async {
    sliderPlacementsRequested.add(placement);
    if (placement == 'onboarding') {
      return [
        SliderModel.fromJson({
          'id': 1,
          'title': 'Milan Autumn',
          'title_translations': {'en': 'Milan Autumn', 'ar': 'خريف ميلانو'},
          'subtitle': 'Onboarding lookbook',
          'subtitle_translations': {'en': 'Onboarding lookbook', 'ar': 'كتالوج الافتتاح'},
          'image': 'https://example.com/s1.jpg',
          'placement': 'onboarding',
          'target_type': 'none',
          'target_id': null,
          'link': null,
        }),
      ];
    }
    return [
      SliderModel.fromJson({
        'id': 2,
        'title': 'Istanbul Silk',
        'title_translations': {'en': 'Istanbul Silk', 'ar': 'حرير إسطنبول'},
        'subtitle': 'Shop Silk Gowns',
        'subtitle_translations': {'en': 'Shop Silk Gowns', 'ar': 'تسوق فساتين الحرير'},
        'image': 'https://example.com/s2.jpg',
        'placement': 'home',
        'target_type': 'category',
        'target_id': 11,
        'link': null,
      }),
    ];
  }

  @override
  Future<List<VendorModel>> getVendors({String search = '', int? categoryId, int page = 1}) async => [];

  @override
  Future<List<CatalogSummaryModel>> getCatalogs({int? vendorId, String search = '', String season = ''}) async => [];

  @override
  Future<List<ProductModel>> getProducts({int? vendorId, int? categoryId, String search = '', String sort = ''}) async {
    productCategoryIdsRequested.add(categoryId);
    return [];
  }

  @override
  Future<List<CategoryModel>> getCategories() async => [];

  @override
  Future<List<VendorOrderModel>> getVendorOrders({String search = '', String status = '', int page = 1}) async => [];

  @override
  Future<List<VendorInquiryModel>> getVendorInquiries({String status = '', String type = '', String search = ''}) async => [];

  @override
  Future<List<VendorCatalogItemModel>> getVendorCatalogs({String status = ''}) async => [];

  @override
  Future<List<NotificationItemModel>> getNotifications() async => [
        NotificationItemModel.fromJson({
          'id': 'n-ticket',
          'type': 'App\\Notifications\\TicketMessageAddedNotification',
          'data': {
            'ticket_id': 42,
            'title': 'New ticket message',
            'message': 'New message on ticket #42',
          },
          'read_at': null,
          'created_at': DateTime.now().toIso8601String(),
        }),
      ];

  @override
  Future<void> markNotificationRead(String id) async {}

  @override
  Future<Map<String, dynamic>> getVendorProfile() async => {
        'vendor': {
          'id': 7,
          'name': {'en': 'Nile Atelier', 'ar': 'أتلييه النيل'},
          'phone': '0100000000',
          'address': 'Cairo',
          'description': {'en': 'Silk atelier', 'ar': 'مصنع حرير'},
        },
      };

  @override
  Future<List<ProductModel>> getVendorProducts({
    String search = '',
    String status = '',
    String approvalStatus = '',
    int page = 1,
  }) async =>
      [
        const ProductModel(
          id: 101,
          vendorId: 7,
          rawName: {'en': 'Silk Evening Gown', 'ar': 'فستان سهرة حرير'},
          slug: 'silk-gown',
          sku: 'DFW-101',
          price: 1500,
          moq: 12,
          sizes: ['M', 'L'],
          isActive: true,
        ),
      ];

  @override
  Future<Map<String, dynamic>> getVendorProductDetail(int productId) async => {
        'product': {
          'id': productId,
          'vendor_id': 7,
          'name': {'en': 'Silk Evening Gown', 'ar': 'فستان سهرة حرير'},
          'slug': 'silk-gown',
          'sku': 'DFW-101',
          'price': 1500,
          'moq': 12,
          'sizes': ['M', 'L'],
          'is_active': true,
          'description': {'en': 'Atelier silk blend.', 'ar': 'حرير فاخر.'},
        },
        'source_images': {},
        'branch_stocks': [
          {'branch_id': 10, 'branch_name': {'en': 'Main Factory', 'ar': 'المصنع الرئيسي'}, 'stock': 40},
        ],
      };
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

  testWidgets('TicketChatScreen allows replies only when pending and supports reload', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'dfw_lang': 'en'});
    final state = AppState();
    await state.load();

    final pendingTicket = TicketModel(
      id: 42,
      subject: 'Fabric MOQ question',
      status: 'pending',
      description: 'Need velvet swatch confirmation.',
      messages: const [
        TicketMessageModel(
          id: 1,
          ticketId: 42,
          senderType: 'admin',
          senderName: 'Support Team',
          message: 'Swatches are ready for pickup.',
        ),
      ],
    );
    final api = _FakeDfwApi(state, ticketToReturn: pendingTicket);

    await tester.pumpWidget(
      MaterialApp(home: TicketChatScreen(state: state, api: api, initialTicket: pendingTicket)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Swatches are ready for pickup.'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(api.getTicketCalls, 1);

    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
    expect(api.getTicketCalls, 2);

    await tester.enterText(find.byType(TextField), 'Thank you, dispatching courier');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(api.sentMessages, ['Thank you, dispatching courier']);

    // Now test resolved ticket locks reply input
    final resolvedTicket = TicketModel(
      id: 43,
      subject: 'Closed issue',
      status: 'resolved',
      description: 'All solved.',
      messages: const [],
    );
    api.ticketToReturn = resolvedTicket;
    await tester.pumpWidget(
      MaterialApp(home: TicketChatScreen(state: state, api: api, initialTicket: resolvedTicket)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });

  testWidgets('Order progress tracker renders pulsing beacon and distinct status colors', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'dfw_lang': 'en'});
    final state = AppState();
    await state.load();

    expect(dfwStatusVisual('pending', state).fg, isNot(equals(dfwStatusVisual('processing', state).fg)));
    expect(dfwStatusVisual('shipped', state).fg, isNot(equals(dfwStatusVisual('delivered', state).fg)));
    expect(dfwStatusVisual('cancelled', state).fg, isNot(equals(dfwStatusVisual('ready_for_pickup', state).fg)));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DfwOrderProgressTracker(
            status: 'processing',
            state: state,
            createdAt: '2026-12-25',
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Order Progress Tracking'), findsOneWidget);
    expect(find.text('Active Stage: Processing'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('VendorProductFormScreen navigates through 5 wizard steps with Next and Previous', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'dfw_lang': 'en'});
    final state = AppState();
    await state.load();

    final fakeApi = _FakeDfwApi(
      state,
      ticketToReturn: const TicketModel(id: 1, subject: 'x', status: 'pending'),
    );

    await tester.pumpWidget(
      MaterialApp(home: VendorProductFormScreen(state: state, api: fakeApi)),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Product Name (EN) *'), 'Silk Gown');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('Previous'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Wholesale Price *'), '1200');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text('Eveningwear'), findsOneWidget);
    expect(find.text('Silk Gowns'), findsOneWidget);
    await tester.tap(find.text('Silk Gowns'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.text('Save Product'), findsOneWidget);

    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5'), findsOneWidget);
  });

  testWidgets('Vendor products tab shows grid layout and opens VendorProductDetailScreen on tap', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'dfw_lang': 'en',
      'dfw_onboarding_seen': true,
      'dfw_auth_token': 'demo-token',
      'dfw_auth_user': '{"id":1,"name":"Factory Owner","role":"vendor","roles":["vendor"],"vendor":{"id":7,"name":{"ar":"أتلييه النيل","en":"Nile Atelier"},"is_demo":true}}',
    });
    final state = AppState();
    await state.load();

    final fakeApi = _FakeDfwApi(
      state,
      ticketToReturn: const TicketModel(id: 1, subject: 'x', status: 'pending'),
    );

    await tester.pumpWidget(MaterialApp(home: VendorShell(state: state, api: fakeApi)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('Silk Evening Gown'), findsOneWidget);
    expect(find.text('MOQ 12'), findsOneWidget);

    await tester.ensureVisible(find.text('Silk Evening Gown'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Silk Evening Gown'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Product Wizard'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Branch Stock Levels'), 250);
    expect(find.text('Branch Stock Levels'), findsOneWidget);
    expect(find.text('Main Factory'), findsOneWidget);
  });

  test('formatDfwDateTime formats relative minutes, days, and AM/PM dates when >= 7 days', () {
    final now = DateTime(2026, 12, 25, 14, 30);

    final fiveMinsAgo = DateTime(2026, 12, 25, 14, 25).toIso8601String();
    expect(formatDfwDateTime(fiveMinsAgo, 'en', now: now), '5 mins ago');
    expect(formatDfwDateTime(fiveMinsAgo, 'ar', now: now), 'منذ 5 دقائق');

    final threeDaysAgo = DateTime(2026, 12, 22, 10, 0).toIso8601String();
    expect(formatDfwDateTime(threeDaysAgo, 'en', now: now), '3 days ago');
    expect(formatDfwDateTime(threeDaysAgo, 'ar', now: now), 'منذ 3 أيام');

    final tenDaysAgo = DateTime(2026, 12, 15, 21, 5).toIso8601String();
    expect(formatDfwDateTime(tenDaysAgo, 'en', now: now), '15 Dec 2026 · 9:05 PM');
    expect(formatDfwDateTime(tenDaysAgo, 'ar', now: now), '15/12/2026 · 9:05 م');

    final morningOld = DateTime(2026, 12, 10, 8, 15).toIso8601String();
    expect(formatDfwDateTime(morningOld, 'en', now: now), '10 Dec 2026 · 8:15 AM');
    expect(formatDfwDateTime(morningOld, 'ar', now: now), '10/12/2026 · 8:15 ص');
  });

  testWidgets('Buyer Account hides vendor card and Vendor Settings includes legal pages', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'dfw_lang': 'en',
      'dfw_onboarding_seen': true,
    });
    final state = AppState();
    await state.load();
    final fakeApi = _FakeDfwApi(
      state,
      ticketToReturn: const TicketModel(id: 1, subject: 'x', status: 'pending'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccountScreen(
            state: state,
            api: fakeApi,
            onRequireAuth: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Factory Owner Dashboard'), findsNothing);
    expect(find.text('Launch Factory Trial'), findsNothing);
    expect(find.text('Privacy & Policies'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: VendorShell(state: state, api: fakeApi)));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Factory'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Privacy & Policies'), 250);
    expect(find.text('About DFW & Support'), findsOneWidget);
    expect(find.text('Privacy & Policies'), findsOneWidget);
  });

  testWidgets('LoginScreen preserves saved accounts after logout and ForgotPasswordScreen is centered', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'dfw_lang': 'en'});
    final state = AppState();
    await state.load();

    // Sign in as vendor then buyer, then log out
    await state.setAuth('t1', {
      'id': 7,
      'name': 'Factory Owner',
      'role': 'vendor',
      'roles': ['vendor'],
      'vendor': {'id': 7, 'name': {'en': 'Nile Atelier'}},
    }, loginHint: 'owner@nile.com');
    await state.setAuth('t2', {
      'id': 9,
      'name': 'Boutique Buyer',
      'email': 'buyer@boutique.com',
      'role': 'user',
    }, loginHint: 'buyer@boutique.com');
    await state.setAuth(null, null); // logout keeps savedAccounts

    expect(state.savedAccounts.length, 2);

    final fakeApi = _FakeDfwApi(
      state,
      ticketToReturn: const TicketModel(id: 1, subject: 'x', status: 'pending'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          state: state,
          api: fakeApi,
          onAuthenticated: () {},
          onContinueAsGuest: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saved Accounts on Device'), findsOneWidget);
    expect(find.text('buyer@boutique.com'), findsNWidgets(2));
    expect(find.text('owner@nile.com'), findsOneWidget);

    await tester.tap(find.text('owner@nile.com'));
    await tester.pumpAndSettle();
    expect(find.text('Factory & Vendor Sign In'), findsOneWidget);

    // Check ForgotPasswordScreen centered layout + prefilled email
    await tester.pumpWidget(
      MaterialApp(
        home: ForgotPasswordScreen(
          state: state,
          api: fakeApi,
          initialEmail: 'owner@nile.com',
          onSuccess: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Center), findsWidgets);
    expect(find.byIcon(Icons.lock_reset_rounded), findsOneWidget);
    expect(find.text('owner@nile.com'), findsOneWidget);
  });

  testWidgets('Profile photo buttons, AR/EN notification redirects, vendor lang reload, and sliders work', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'dfw_lang': 'en',
      'dfw_onboarding_seen': true,
      'dfw_auth_token': 'tok',
      'dfw_auth_user': '{"id":1,"name":"Owner","email":"o@test.com","role":"vendor","roles":["vendor"],"vendor":{"id":7,"name":{"ar":"أتلييه النيل","en":"Nile Atelier"}}}',
    });
    final state = AppState();
    await state.load();
    final fakeApi = _FakeDfwApi(
      state,
      ticketToReturn: const TicketModel(id: 42, subject: 'Ticket 42', status: 'pending'),
    );

    // 1. User EditProfileScreen has photo picker button
    await tester.pumpWidget(MaterialApp(home: EditProfileScreen(state: state, api: fakeApi)));
    await tester.pumpAndSettle();
    expect(find.text('Change Profile Photo'), findsOneWidget);

    // 2. VendorProfileEditScreen has factory logo picker button
    await tester.pumpWidget(MaterialApp(home: VendorProfileEditScreen(state: state, api: fakeApi)));
    await tester.pumpAndSettle();
    expect(find.text('Change Factory Logo'), findsOneWidget);

    // 3. Notifications AR/EN localization (backend NotificationResource + fallback) + tap redirect
    final nBackend = NotificationItemModel.fromJson({
      'id': 'n-backend',
      'type': 'custom_admin_broadcast',
      'title': 'Winter Expo Live',
      'message': 'Visit Hall B now.',
      'title_translations': {'en': 'Winter Expo Live', 'ar': 'معرض الشتاء مباشر الآن'},
      'message_translations': {'en': 'Visit Hall B now.', 'ar': 'قم بزيارة القاعة ب الآن.'},
      'is_read': false,
      'data': {'ticket_id': 42},
    });
    expect(nBackend.localizedTitle('en'), 'Winter Expo Live');
    expect(nBackend.localizedTitle('ar'), 'معرض الشتاء مباشر الآن');
    expect(nBackend.localizedBody('ar'), 'قم بزيارة القاعة ب الآن.');
    expect(nBackend.isRead, isFalse);

    final n = NotificationItemModel.fromJson({
      'id': 'n-1',
      'type': 'App\\Notifications\\TicketMessageAddedNotification',
      'data': {'ticket_id': 42, 'title': 'New ticket message', 'message': 'New message on ticket #42'},
    });
    expect(n.localizedTitle('en'), 'Support Ticket Update');
    expect(n.localizedTitle('ar'), 'تحديث تذكرة الدعم الفني');

    await tester.pumpWidget(MaterialApp(home: NotificationsScreen(state: state, api: fakeApi)));
    await tester.pumpAndSettle();
    expect(find.text('Support Ticket Update'), findsOneWidget);
    await tester.tap(find.text('Support Ticket Update'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketChatScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // Empty locale maps must never stringify as "{en: , ar: }"
    expect(pickLocaleText({'en': '', 'ar': ''}, 'en'), '');

    // 4. HomeScreen & OnboardingScreen show slider images without overlaid text + target routing
    await tester.pumpWidget(MaterialApp(home: OnboardingScreen(state: state, api: fakeApi, onComplete: () {})));
    await tester.pumpAndSettle();
    expect(fakeApi.sliderPlacementsRequested, contains('onboarding'));
    expect(find.text('Milan Autumn'), findsNothing);
    expect(find.text('DIGITAL SHOWROOMS 3D'), findsNothing);
    expect(find.byType(DfwNetworkImage), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomeScreen(state: state, api: fakeApi, onNavigateTab: (_) {}))));
    await tester.pumpAndSettle();
    expect(fakeApi.sliderPlacementsRequested, contains('home'));
    expect(find.byType(DfwErrorState), findsNothing);
    expect(find.byType(DfwSlidersCarousel), findsOneWidget);
    expect(find.text('Istanbul Silk'), findsNothing);
    expect(find.text('Shop Silk Gowns'), findsNothing);

    await tester.tap(find.byType(DfwSlidersCarousel));
    await tester.pumpAndSettle();
    expect(fakeApi.productCategoryIdsRequested, contains(11));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // 5. VendorShell reloads dashboard translations when language switches EN -> AR
    await tester.pumpWidget(MaterialApp(home: VendorShell(state: state, api: fakeApi)));
    await tester.pumpAndSettle();
    final initialCalls = fakeApi.getVendorDashboardCalls;
    expect(find.text('Factory Dashboard'), findsOneWidget);

    await state.setLang('ar');
    await tester.pumpAndSettle();
    expect(fakeApi.getVendorDashboardCalls, greaterThan(initialCalls));
    expect(find.text('لوحة تحكم المصنع'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
