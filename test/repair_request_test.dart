import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:admin_mobile_app/core/network/api_client.dart';
import 'package:admin_mobile_app/data/models/repair_request_model.dart';
import 'package:admin_mobile_app/presentation/pages/repair_request_details_page.dart';

void main() {
  setUpAll(() {
    final getIt = GetIt.instance;
    if (!getIt.isRegistered<ApiClient>()) {
      getIt.registerLazySingleton<ApiClient>(
        () => ApiClient(
          baseUrl: 'http://localhost:5001/api',
          navigatorKey: GlobalKey<NavigatorState>(),
        ),
      );
    }
  });

  group('RepairRequestModel Tests', () {
    test('JSON serialization & deserialization works accurately', () {
      final json = {
        'id': 'repair-123',
        'ticket': 'TKT-000100',
        'department': 'HVAC',
        'category': 'AC Cooling Issue',
        'priority': 'High',
        'status': 'In Progress',
        'description': 'AC is leaking water and not cooling',
        'propertyId': 'prop-456',
        'propertyName': 'Palm Residency Villa 12',
        'roomId': 'room-789',
        'roomNumber': 'Room 101',
        'staffId': 'staff-999',
        'staffName': 'Ahmed Mechanic',
        'images': ['https://example.com/leak.jpg'],
        'createdAt': '2026-10-15T04:00:00Z',
      };

      final model = RepairRequestModel.fromJson(json);

      expect(model.id, 'repair-123');
      expect(model.ticket, 'TKT-000100');
      expect(model.department, 'HVAC');
      expect(model.category, 'AC Cooling Issue');
      expect(model.priority, 'High');
      expect(model.status, 'In Progress');
      expect(model.propertyName, 'Palm Residency Villa 12');
      expect(model.roomNumber, 'Room 101');
      expect(model.staffName, 'Ahmed Mechanic');
      expect(model.images.length, 1);
      expect(model.images.first, 'https://example.com/leak.jpg');
    });
  });

  group('RepairRequestDetailsPage UI Tests', () {
    testWidgets('Displays ticket details, status, and assigned technician read-only',
        (WidgetTester tester) async {
      const sampleRepair = RepairRequestModel(
        id: 'rep-1',
        ticket: 'TKT-2026-09',
        department: 'Electrical',
        category: 'Power Flickering',
        priority: 'High',
        status: 'In Progress',
        description: 'Frequent flickering lights in living area.',
        propertyId: 'prop-1',
        propertyName: 'Skyline Heights',
        roomNumber: 'Apt 402',
        staffName: 'Rashid Electrician',
        images: [],
        createdAt: '2026-10-15T04:00:00Z',
        updatedAt: '2026-10-15T04:00:00Z',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: RepairRequestDetailsPage(repair: sampleRepair),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Ticket header & status chip
      expect(find.text('Ticket TKT-2026-09'), findsOneWidget);
      expect(find.text('In Progress'), findsWidgets);
      expect(find.text('Power Flickering'), findsOneWidget);
      expect(find.text('Electrical Department'), findsOneWidget);

      // Verify Assigned Staff / Technician card
      expect(find.text('Technician & Duty Assignment'), findsOneWidget);
      expect(find.text('Assigned: Rashid Electrician'), findsOneWidget);
      expect(find.text('Assigned by Property Admin for maintenance'), findsOneWidget);

      // Verify Property & Room
      expect(find.text('Skyline Heights'), findsOneWidget);
      expect(find.text('Unit / Room: Apt 402'), findsOneWidget);

      // Verify Description
      expect(find.text('Frequent flickering lights in living area.'), findsOneWidget);
    });
  });
}
