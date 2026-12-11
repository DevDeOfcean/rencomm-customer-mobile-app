import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'my_leases_page.dart';
import 'payment_history_page.dart';
import 'repair_request_list_page.dart';
import 'my_documents_page.dart';
import 'my_enquiries_page.dart';
import 'my_wishlist_page.dart';
import 'family_members_page.dart';
import 'notifications_page.dart';
import 'property_search_page.dart';
import 'login_page.dart';
import 'my_profile_page.dart';
import 'settings_page.dart';
import 'customer_tenant_feature_gate_page.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/notification/notification_bloc.dart';
import '../../core/theme/app_theme.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final user = (state is AuthAuthenticated) ? state.user : null;
            final isCustomer = user?.role == 'customer';
            final initial = (user != null && user.name.trim().isNotEmpty)
                ? user.name.trim()[0].toUpperCase()
                : 'U';

            return Column(
              children: [
                // Interactive User Header Card (Tappable to My Profile)
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MyProfilePage()),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.gray200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: isCustomer
                              ? const Color(0xFF0D9488).withValues(alpha: 0.12)
                              : theme.colorScheme.primary.withValues(alpha: 0.12),
                          child: Text(
                            initial,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: isCustomer
                                  ? const Color(0xFF0F766E)
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Guest User',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? 'No email provided',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isCustomer
                                      ? const Color(0xFFECFDF5)
                                      : const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isCustomer
                                        ? const Color(0xFFA7F3D0)
                                        : const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: Text(
                                  isCustomer ? 'Customer Account' : 'Active Tenant',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isCustomer
                                        ? const Color(0xFF047857)
                                        : theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // My Profile Menu Item (Leading to My Profile & Edit Profile)
                _buildProfileMenuItem(
                  context,
                  Icons.person_outline_rounded,
                  'My Profile',
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MyProfilePage()),
                    );
                  },
                  subtitle: 'Personal details, phone, Qatar ID & edit profile',
                ),

                // Customer vs Tenant Menu Items
                if (isCustomer) ...[
                  _buildProfileMenuItem(
                    context,
                    Icons.description_rounded,
                    'My Leases',
                    () => _openCustomerTenantFeature(
                      context,
                      title: 'My Leases',
                      pageBuilder: (tenantId) =>
                          MyLeasesPage(tenantId: tenantId),
                    ),
                    subtitle: 'View your lease details',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.payment_rounded,
                    'Payment History',
                    () => _openCustomerTenantFeature(
                      context,
                      title: 'Payment History',
                      pageBuilder: (tenantId) =>
                          PaymentHistoryPage(tenantId: tenantId),
                    ),
                    subtitle: 'View rent payments and balances',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.home_repair_service_outlined,
                    'Services',
                    () => _openCustomerTenantFeature(
                      context,
                      title: 'Services',
                      pageBuilder: (tenantId) =>
                          RepairRequestListPage(tenantId: tenantId),
                    ),
                    subtitle: 'View repairs and extra service requests',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.group_outlined,
                    'Family Members',
                    () => _openCustomerTenantFeature(
                      context,
                      title: 'Family Members',
                      pageBuilder: (tenantId) =>
                          FamilyMembersPage(tenantId: tenantId),
                    ),
                    subtitle: 'View and manage household members',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.folder_outlined,
                    'My Documents',
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MyDocumentsPage()),
                      );
                    },
                    subtitle: 'Upload & view Qatar ID, Passport, other docs',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.favorite_border_rounded,
                    'My Wishlist',
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MyWishlistPage()),
                      );
                    },
                    subtitle: 'View your saved properties',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.question_answer_outlined,
                    'My Enquiries',
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MyEnquiriesPage()),
                      );
                    },
                    subtitle: 'View sent property inquiries & status',
                  ),
                  _buildProfileMenuItem(
                    context,
                    Icons.home_work_outlined,
                    'Explore Properties',
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PropertySearchPage(isGuest: false),
                        ),
                      );
                    },
                    subtitle: 'Browse available rentals & villas',
                  ),
                ] else ...[
                  // Tenant menu items
                  _buildProfileMenuItem(context, Icons.description_outlined, 'My Leases', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MyLeasesPage()));
                  }),
                  _buildProfileMenuItem(context, Icons.payment_outlined, 'Payment History', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentHistoryPage()));
                  }),
                  _buildProfileMenuItem(context, Icons.home_repair_service_outlined, 'Services', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const RepairRequestListPage()));
                  }),
                  _buildProfileMenuItem(context, Icons.folder_outlined, 'My Documents', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MyDocumentsPage()));
                  }),
                  _buildProfileMenuItem(context, Icons.group_outlined, 'Family Members', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyMembersPage()));
                  }),
                  _buildProfileMenuItem(context, Icons.favorite_border_rounded, 'My Wishlist', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MyWishlistPage()),
                    );
                  }),
                  _buildProfileMenuItem(context, Icons.help_outline_rounded, 'My Enquiries', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEnquiriesPage()));
                  }),
                ],

                // Common items
                BlocBuilder<NotificationBloc, NotificationState>(
                  builder: (context, notifState) {
                    final unreadCount = notifState is NotificationLoaded ? notifState.unreadCount : 0;
                    return _buildProfileMenuItem(
                      context,
                      Icons.notifications_outlined,
                      'Notifications',
                      () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
                      },
                      trailing: unreadCount > 0
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.errorColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$unreadCount new',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null,
                    );
                  },
                ),
                _buildProfileMenuItem(
                  context,
                  Icons.settings_rounded,
                  'Settings',
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsPage()),
                    );
                  },
                ),
                _buildProfileMenuItem(context, Icons.contact_support_rounded, 'Contact Us', () async {
                  final url = Uri.parse('https://example.com/contact');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                }),
                _buildProfileMenuItem(context, Icons.info_outline_rounded, 'About Us', () async {
                  final url = Uri.parse('https://example.com/about');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                }),
                const SizedBox(height: 24),

                _buildProfileMenuItem(
                  context,
                  Icons.logout_rounded,
                  'Logout',
                  () {
                    context.read<AuthBloc>().add(const AuthLogoutRequested());
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                    );
                  },
                  isDestructive: true,
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }

  void _openCustomerTenantFeature(
    BuildContext context, {
    required String title,
    required Widget Function(String tenantId) pageBuilder,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerTenantFeatureGatePage(
          title: title,
          pageBuilder: pageBuilder,
        ),
      ),
    );
  }

  Widget _buildProfileMenuItem(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap, {
    String? subtitle,
    bool isDestructive = false,
    Widget? trailing,
  }) {
    final color = isDestructive ? Colors.red : Theme.of(context).colorScheme.primary;

    return ListTile(
      leading: Icon(icon, color: color, size: 24),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: isDestructive ? Colors.red : null,
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade500))
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null) trailing,
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        ],
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      onTap: onTap,
    );
  }
}
