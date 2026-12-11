import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import 'guest_profile_page.dart';
import 'home_dashboard_page.dart';
import 'property_search_page.dart';
import 'my_leases_page.dart';
import 'repair_request_list_page.dart';
import 'my_enquiries_page.dart';
import 'profile_page.dart';

class MainPage extends StatefulWidget {
  final bool isGuest;
  const MainPage({super.key, this.isGuest = false});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final isGuest = widget.isGuest || authState is AuthGuestMode;
    final isCustomer = authState is AuthAuthenticated && authState.user.role == 'customer';

    final List<Widget> pages = isGuest
        ? const [
            PropertySearchPage(isGuest: true),
            GuestProfilePage(),
          ]
        : isCustomer
            ? const [
                HomeDashboardPage(),
                PropertySearchPage(isGuest: false),
                MyEnquiriesPage(),
                ProfilePage(),
              ]
            : const [
                HomeDashboardPage(),
                PropertySearchPage(),
                MyLeasesPage(),
                RepairRequestListPage(),
                ProfilePage(),
              ];

    final maxIndex = pages.length - 1;
    final safeIndex = _currentIndex > maxIndex ? 0 : _currentIndex;

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: safeIndex,
        isGuest: isGuest,
        isCustomer: isCustomer,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}
