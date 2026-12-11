import 'package:flutter_test/flutter_test.dart';

import 'package:admin_mobile_app/core/models/property_model.dart'
    as property_data;
import 'package:admin_mobile_app/data/models/dashboard_models.dart'
    as dashboard_data;

void main() {
  test('property location falls back to locality when address is blank', () {
    final property = property_data.PropertyModel.fromJson(const {
      'id': 'property-1',
      'name': 'Test Property',
      'type': 'FLAT',
      'address': ' ',
      'city': 'Doha',
      'state': 'Doha Municipality',
      'country': 'Qatar',
    });

    expect(property.locationLabel, 'Doha, Doha Municipality, Qatar');
    expect(
      property.toDashboardProperty().locationLabel,
      'Doha, Doha Municipality, Qatar',
    );
  });

  test('property counts include rooms nested under floors', () {
    final property = property_data.PropertyModel.fromJson(const {
      'id': 'property-1',
      'name': 'Test Property',
      'type': 'FLAT',
      'createdAt': '',
      'updatedAt': '',
      'floors': [
        {
          'id': 'floor-1',
          'number': '1',
          'propertyId': 'property-1',
          'rooms': [
            {
              'id': 'room-1',
              'number': '101',
              'type': 'Studio',
              'propertyId': 'property-1',
              'status': 'available',
            },
          ],
        },
      ],
    });

    expect(property.toDashboardProperty().floorCount, 1);
    expect(property.toDashboardProperty().roomCount, 1);
  });

  test('dashboard property counts rooms nested under floors', () {
    final property = dashboard_data.PropertyModel.fromJson(const {
      'id': 'property-1',
      'name': 'Test Property',
      'type': 'FLAT',
      'images': [],
      'floors': [
        {
          'rooms': [
            {'id': 'room-1', 'number': '101'},
            {'id': 'room-2', 'number': '102'},
          ],
        },
      ],
    });

    expect(property.floorCount, 1);
    expect(property.roomCount, 2);
  });
}
