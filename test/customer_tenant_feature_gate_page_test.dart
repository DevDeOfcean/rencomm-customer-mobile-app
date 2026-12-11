import 'dart:async';

import 'package:admin_mobile_app/presentation/pages/customer_tenant_feature_gate_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'shows an animated tenant check and an empty state when unmatched',
      (tester) async {
    final lookup = Completer<String?>();

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerTenantFeatureGatePage(
          title: 'My Leases',
          tenantIdLookup: () => lookup.future,
          pageBuilder: (tenantId) => const SizedBox.shrink(),
        ),
      ),
    );

    expect(find.textContaining('Checking if you are a tenant'), findsOneWidget);

    lookup.complete(null);
    await tester.pumpAndSettle();

    expect(find.text('No tenant data yet'), findsOneWidget);
    expect(find.textContaining('registers a tenancy'), findsOneWidget);
  });

  testWidgets('opens the tenant screen when a matching tenant is found',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerTenantFeatureGatePage(
          title: 'My Leases',
          tenantIdLookup: () async => 'tenant-123',
          pageBuilder: (tenantId) => Scaffold(
            body: Text('Tenant data for $tenantId'),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Tenant data for tenant-123'), findsOneWidget);
  });
}
