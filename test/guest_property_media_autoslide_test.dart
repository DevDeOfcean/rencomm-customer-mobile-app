import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:admin_mobile_app/data/models/dashboard_models.dart';
import 'package:admin_mobile_app/presentation/pages/property_details_page.dart';

void main() {
  testWidgets('guest property media advances after a slow interval',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: PropertyDetailsPage(
          property: _propertyWithMedia(),
          isGuest: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 / 2'), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.text('2 / 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('signed-in property media does not auto-advance', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: PropertyDetailsPage(
          property: _propertyWithMedia(),
          isGuest: false,
        ),
      ),
    );
    await tester.pump();

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.text('1 / 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

PropertyModel _propertyWithMedia() {
  return PropertyModel(
    id: 'property-1',
    name: 'Test Property',
    type: 'FLAT',
    images: const [
      'https://example.invalid/first.jpg',
      'https://example.invalid/second.jpg',
    ],
  );
}
