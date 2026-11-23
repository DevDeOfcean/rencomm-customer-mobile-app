import 'package:flutter/material.dart';

import '../../presentation/pages/splash_page.dart';
import '../../presentation/pages/login_page.dart';
import '../../presentation/pages/register_page.dart';
import '../../presentation/pages/otp_verification_page.dart';
import '../../presentation/pages/home_dashboard_page.dart';
import '../../presentation/pages/property_search_page.dart';
import '../../presentation/pages/property_details_page.dart';
import '../../presentation/pages/my_leases_page.dart';
import '../../presentation/pages/payment_history_page.dart';
import '../../presentation/pages/repair_request_list_page.dart';
import '../../presentation/pages/create_repair_request_page.dart';
import '../../presentation/pages/repair_request_details_page.dart';
import '../../presentation/pages/notifications_page.dart';
import '../../presentation/pages/my_documents_page.dart';
import '../../presentation/pages/family_members_page.dart';
import '../../presentation/pages/my_enquiries_page.dart';
import '../../presentation/pages/profile_page.dart';
import '../../presentation/pages/settings_page.dart';

import 'app_routes.dart';
import '../../data/models/dashboard_models.dart';

import '../../data/models/repair_request_model.dart';

class AppRoutesList {
  AppRoutesList._();

  static Map<String, WidgetBuilder> get routes => {
        AppRoutes.splash: (_) => const SplashPage(),

        AppRoutes.login: (_) => const LoginPage(),
        AppRoutes.register: (_) => const RegisterPage(),

        AppRoutes.otp: (context) {
          final phone = ModalRoute.of(context)?.settings.arguments as String? ?? '';
          return OtpVerificationPage(phone: phone);
        },

        AppRoutes.dashboard: (_) => const HomeDashboardPage(),

        AppRoutes.propertySearch: (_) => const PropertySearchPage(),

        AppRoutes.propertyDetails: (context) {
          final prop = ModalRoute.of(context)?.settings.arguments;
          if (prop is PropertyModel) {
            return PropertyDetailsPage(property: prop);
          }
          return const Scaffold(
            body: Center(child: Text('Property details not found')),
          );
        },

        AppRoutes.myLeases: (_) => const MyLeasesPage(),

        AppRoutes.paymentHistory: (_) => const PaymentHistoryPage(),

        AppRoutes.repairRequests: (_) => const RepairRequestListPage(),
        AppRoutes.services: (_) => const RepairRequestListPage(),

        AppRoutes.createRepairRequest: (_) =>
            const CreateRepairRequestPage(),
        AppRoutes.createService: (_) =>
            const CreateRepairRequestPage(),

        AppRoutes.repairRequestDetails: (context) {
          final repair = ModalRoute.of(context)?.settings.arguments;
          if (repair is RepairRequestModel) {
            return RepairRequestDetailsPage(repair: repair);
          }
          return const Scaffold(
            body: Center(child: Text('No service request details found')),
          );
        },
        AppRoutes.serviceDetails: (context) {
          final repair = ModalRoute.of(context)?.settings.arguments;
          if (repair is RepairRequestModel) {
            return RepairRequestDetailsPage(repair: repair);
          }
          return const Scaffold(
            body: Center(child: Text('No service request details found')),
          );
        },

        AppRoutes.notifications: (_) =>
            const NotificationsPage(),

        AppRoutes.documents: (_) =>
            const MyDocumentsPage(),

        AppRoutes.familyMembers: (_) =>
            const FamilyMembersPage(),

        AppRoutes.enquiries: (_) =>
            const MyEnquiriesPage(),

        AppRoutes.profile: (_) =>
            const ProfilePage(),

        AppRoutes.settings: (_) =>
            const SettingsPage(),
      };

  static String get initialRoute => AppRoutes.splash;
}