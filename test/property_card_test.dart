import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:admin_mobile_app/presentation/widgets/property_card.dart';

void main() {
  testWidgets('property card leaves enquiry action for property details',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PropertyCard(
            imageUrl: '',
            name: 'Test Property',
            location: 'Test Location',
            price: '1,000',
            rating: 4.5,
            isAvailable: true,
            floorCount: 3,
            roomCount: 8,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Enquire'), findsNothing);
    expect(find.text('1,000 /month'), findsOneWidget);
    expect(find.text('3 floors · 8 rooms'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
  });

  testWidgets('optional guest contact action remains available',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PropertyCard(
            imageUrl: '',
            name: 'Test Property',
            location: 'Test Location',
            price: '1,000',
            rating: 4.5,
            isAvailable: true,
            onAction: () {},
            actionLabel: 'Contact Admin',
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Contact Admin'), findsOneWidget);
  });
}
