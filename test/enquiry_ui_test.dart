import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import 'package:admin_mobile_app/core/network/api_client.dart';
import 'package:admin_mobile_app/core/routes/app_routes.dart';
import 'package:admin_mobile_app/domain/entities/user.dart';
import 'package:admin_mobile_app/data/models/dashboard_models.dart';
import 'package:admin_mobile_app/presentation/blocs/auth/auth_bloc.dart';
import 'package:admin_mobile_app/presentation/blocs/auth/auth_event.dart';
import 'package:admin_mobile_app/presentation/blocs/auth/auth_state.dart';
import 'package:admin_mobile_app/presentation/blocs/dashboard/dashboard_bloc.dart';
import 'package:admin_mobile_app/presentation/blocs/dashboard/dashboard_event.dart';
import 'package:admin_mobile_app/presentation/blocs/dashboard/dashboard_state.dart';
import 'package:admin_mobile_app/presentation/blocs/notification/notification_bloc.dart';
import 'package:admin_mobile_app/presentation/pages/home_dashboard_page.dart';
import 'package:admin_mobile_app/presentation/pages/my_enquiries_page.dart';

class FakeAuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  FakeAuthBloc()
      : super(
          const AuthAuthenticated(
            User(
              id: 'test-tenant-id',
              name: 'Test Tenant',
              email: 'tenant@test.com',
              role: 'tenant',
              phone: '1234567890',
              permissions: [],
            ),
          ),
        );
}

class FakeDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  FakeDashboardBloc()
      : super(
          DashboardLoaded(
            DashboardData(
              stats: DashboardStats(
                activeLeases: 1,
                pendingRepairs: 0,
                documentsCount: 2,
              ),
              featuredProperties: [],
              nearbyProperties: [],
            ),
          ),
        ) {
    on<LoadDashboardData>((event, emit) {});
  }
}

class FakeNotificationBloc extends Bloc<NotificationEvent, NotificationState>
    implements NotificationBloc {
  FakeNotificationBloc()
      : super(const NotificationLoaded(notifications: [], unreadCount: 0)) {
    on<NotificationEvent>((event, emit) {});
  }
}

void main() {
  setUpAll(() {
    final getIt = GetIt.instance;
    if (!getIt.isRegistered<ApiClient>()) {
      getIt.registerLazySingleton<ApiClient>(
        () => ApiClient(
          baseUrl: 'http://127.0.0.1:5001',
          navigatorKey: GlobalKey<NavigatorState>(),
        ),
      );
    }
  });

  testWidgets('MyEnquiriesPage UI renders correctly and opens new enquiry modal',
      (WidgetTester tester) async {
    final fakeAuthBloc = FakeAuthBloc();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: fakeAuthBloc,
          child: const MyEnquiriesPage(),
        ),
      ),
    );

    await tester.pump();

    // Verify AppBar Title
    expect(find.text('My Enquiries'), findsOneWidget);

    // Verify Search bar
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Search enquiries...'), findsOneWidget);

    // Verify Filter Chips
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Called'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);

    // Verify Floating Action Button (+ New Enquiry)
    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget);

    // Tap on FAB to open bottom sheet
    await tester.tap(fab);
    await tester.pump(const Duration(milliseconds: 500));

    // Verify "Submit New Enquiry" Bottom Sheet opened in the UI
    expect(find.text('Submit New Enquiry'), findsOneWidget);
    expect(find.text('Enquiry Type *'), findsOneWidget);
    expect(find.text('Details / Description *'), findsOneWidget);
    expect(find.text('Submit Enquiry'), findsOneWidget);

    // Enter text in Details field
    final detailsInput = find.widgetWithText(
      TextField,
      'Enter your inquiry questions or details here...',
    );
    expect(detailsInput, findsOneWidget);
    await tester.enterText(detailsInput, 'Need to visit villa on Sunday');
    await tester.pump();

    expect(find.text('Need to visit villa on Sunday'), findsOneWidget);
  });

  testWidgets(
      'HomeDashboardPage Documents stat card is interactive and navigates to AppRoutes.documents',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fakeAuthBloc = FakeAuthBloc();
    final fakeDashboardBloc = FakeDashboardBloc();
    final fakeNotificationBloc = FakeNotificationBloc();
    bool navigatedToDocuments = false;

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.documents: (context) {
            navigatedToDocuments = true;
            return const Scaffold(body: Text('Documents Screen Opened'));
          },
        },
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
            BlocProvider<DashboardBloc>.value(value: fakeDashboardBloc),
            BlocProvider<NotificationBloc>.value(value: fakeNotificationBloc),
          ],
          child: const HomeDashboardPage(),
        ),
      ),
    );

    await tester.pump();

    // Verify Documents stat card is rendered with count "2" and label "Documents"
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Tap the Documents stat card
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();

    // Verify navigation was triggered and Documents screen opened!
    expect(navigatedToDocuments, isTrue);
    expect(find.text('Documents Screen Opened'), findsOneWidget);
  });
}
