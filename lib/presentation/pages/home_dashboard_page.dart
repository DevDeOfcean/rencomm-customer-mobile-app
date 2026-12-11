import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/property_card.dart';
import '../widgets/category_chip.dart';
import '../widgets/ad_banner_carousel.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/dashboard/dashboard_bloc.dart';
import '../blocs/dashboard/dashboard_event.dart';
import '../blocs/dashboard/dashboard_state.dart';
import '../blocs/notification/notification_bloc.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/wishlist_service.dart';
import '../../core/theme/app_theme.dart';
import 'property_search_page.dart';

class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});

  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage> {
  @override
  void initState() {
    super.initState();
    WishlistService.instance.ensureLoaded();
    context.read<DashboardBloc>().add(const LoadDashboardData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            context.read<DashboardBloc>().add(const LoadDashboardData());
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AdBannerCarousel(adType: 'customer'),
                const SizedBox(height: 16),
                // Header & Location
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    final rawName = (state is AuthAuthenticated)
                        ? state.user.name.trim()
                        : '';
                    final String firstName;
                    if (rawName.isNotEmpty) {
                      final first = rawName.split(' ')[0];
                      firstName = first[0].toUpperCase() + first.substring(1);
                    } else {
                      firstName = 'Guest';
                    }
                    final isAuth = state is AuthAuthenticated;
                    final userName = rawName.isNotEmpty ? rawName : 'Guest';
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAuth ? 'Welcome back' : 'Welcome to Rencomm',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.gray500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Hi, $firstName 👋',
                              style: GoogleFonts.inter(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.gray900,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            BlocBuilder<NotificationBloc, NotificationState>(
                              builder: (context, notifState) {
                                final unreadCount =
                                    notifState is NotificationLoaded
                                        ? notifState.unreadCount
                                        : 0;
                                return Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                          Icons.notifications_outlined,
                                          size: 26),
                                      color: AppTheme.gray800,
                                      tooltip: 'Notifications',
                                      onPressed: () {
                                        Navigator.pushNamed(
                                            context, AppRoutes.notifications);
                                      },
                                    ),
                                    if (unreadCount > 0)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: AppTheme.errorColor,
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 16,
                                            minHeight: 16,
                                          ),
                                          child: Text(
                                            unreadCount > 9
                                                ? '9+'
                                                : '$unreadCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              height: 1,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(width: 4),
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.12),
                              child: Text(
                                userName.isNotEmpty
                                    ? userName[0].toUpperCase()
                                    : 'U',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                // Search Bar & Filter
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PropertySearchPage(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: TextField(
                          enabled: false,
                          decoration: InputDecoration(
                            hintText: 'Search by property name, area...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PropertySearchPage(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.shade100),
                        ),
                        child: const Icon(
                          Icons.tune,
                          color: Colors.blue,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Dashboard Bloc Builder
                BlocBuilder<DashboardBloc, DashboardState>(
                  builder: (context, state) {
                    if (state is DashboardLoading) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is DashboardError) {
                      return Center(
                          child: Text(state.message,
                              style: const TextStyle(color: Colors.red)));
                    } else if (state is DashboardLoaded) {
                      final data = state.data;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Stats
                          Row(
                            children: [
                              _buildStatCard(
                                  context,
                                  '${data.stats.activeLeases}',
                                  'Active Lease',
                                  Icons.home_rounded,
                                  Colors.green, onTap: () async {
                                await Navigator.pushNamed(
                                    context, AppRoutes.myLeases);
                                if (context.mounted) {
                                  context
                                      .read<DashboardBloc>()
                                      .add(const LoadDashboardData());
                                }
                              }),
                              const SizedBox(width: 16),
                              _buildStatCard(
                                  context,
                                  '${data.stats.pendingRepairs}',
                                  'Services',
                                  Icons.home_repair_service_rounded,
                                  Colors.orange, onTap: () async {
                                await Navigator.pushNamed(
                                    context, AppRoutes.repairRequests);
                                if (context.mounted) {
                                  context
                                      .read<DashboardBloc>()
                                      .add(const LoadDashboardData());
                                }
                              }),
                              const SizedBox(width: 16),
                              _buildStatCard(
                                  context,
                                  '${data.stats.documentsCount}',
                                  'Documents',
                                  Icons.description_rounded,
                                  Theme.of(context).colorScheme.primary,
                                  onTap: () async {
                                await Navigator.pushNamed(
                                    context, AppRoutes.documents);
                                if (context.mounted) {
                                  context
                                      .read<DashboardBloc>()
                                      .add(const LoadDashboardData());
                                }
                              }),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildQuickPaymentBanner(context),
                          const SizedBox(height: 32),

                          // Categories
                          Text(
                            'Browse Categories',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                CategoryChip(
                                  label: 'Apartment',
                                  icon: Icons.apartment_rounded,
                                  isSelected: false,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const PropertySearchPage(
                                                initialCategory: 'Apartment'),
                                      ),
                                    );
                                  },
                                ),
                                CategoryChip(
                                  label: 'Villa',
                                  icon: Icons.villa_rounded,
                                  isSelected: false,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const PropertySearchPage(
                                                initialCategory: 'Villa'),
                                      ),
                                    );
                                  },
                                ),
                                CategoryChip(
                                  label: 'Studio',
                                  icon: Icons.meeting_room_rounded,
                                  isSelected: false,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const PropertySearchPage(
                                                initialCategory: 'Studio'),
                                      ),
                                    );
                                  },
                                ),
                                CategoryChip(
                                  label: 'Office',
                                  icon: Icons.business_rounded,
                                  isSelected: false,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const PropertySearchPage(
                                                initialCategory: 'Office'),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Featured Properties
                          if (data.featuredProperties.isNotEmpty) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Featured Properties',
                                    style:
                                        Theme.of(context).textTheme.titleLarge),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const PropertySearchPage(),
                                      ),
                                    );
                                  },
                                  child: const Text('See All'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...data.featuredProperties.map((prop) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: ListenableBuilder(
                                    listenable: WishlistService.instance,
                                    builder: (context, _) => PropertyCard(
                                      imageUrl: prop.images.isNotEmpty
                                          ? prop.images[0]
                                          : 'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267',
                                      name: prop.name,
                                      location: prop.address ?? 'Dubai',
                                      price: prop.priceLabel,
                                      rating: 4.8,
                                      isAvailable: true,
                                      floorCount: prop.floorCount,
                                      roomCount: prop.roomCount,
                                      showWishlistButton: true,
                                      isWishlisted: WishlistService.instance.isWishlisted(prop.id),
                                      onWishlistToggle: () => WishlistService.instance.toggle(prop),
                                      onTap: () {
                                        Navigator.pushNamed(
                                            context, '/property-details',
                                            arguments: prop);
                                      },
                                    ),
                                  ),
                                )),
                            const SizedBox(height: 16),
                          ],

                          // Nearby Properties
                          if (data.nearbyProperties.isNotEmpty) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Nearby Properties',
                                    style:
                                        Theme.of(context).textTheme.titleLarge),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const PropertySearchPage(),
                                      ),
                                    );
                                  },
                                  child: const Text('See All'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...data.nearbyProperties.map((prop) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: ListenableBuilder(
                                    listenable: WishlistService.instance,
                                    builder: (context, _) => PropertyCard(
                                      imageUrl: prop.images.isNotEmpty
                                          ? prop.images[0]
                                          : 'https://images.unsplash.com/photo-1512917774080-9991f1c4c750',
                                      name: prop.name,
                                      location: prop.address ?? 'Dubai',
                                      price: prop.priceLabel,
                                      rating: 4.9,
                                      isAvailable: true,
                                      floorCount: prop.floorCount,
                                      roomCount: prop.roomCount,
                                      showWishlistButton: true,
                                      isWishlisted: WishlistService.instance.isWishlisted(prop.id),
                                      onWishlistToggle: () => WishlistService.instance.toggle(prop),
                                      onTap: () {
                                        Navigator.pushNamed(
                                            context, '/property-details',
                                            arguments: prop);
                                      },
                                    ),
                                  ),
                                )),
                          ],
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String count, String label,
      IconData icon, Color color,
      {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                count,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickPaymentBanner(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primaryColor,
            primaryColor.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            color: Colors.white,
            size: 28,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rent & Payments',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Record payment & download receipts',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.paymentHistory);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              elevation: 0,
            ),
            child: const Text(
              'View',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
