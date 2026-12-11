import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/di/injection_container.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/property_repository.dart';
import '../widgets/property_enquiry_modal.dart';
import '../widgets/repair_media_widgets.dart';
import 'login_page.dart';
import '../../data/models/dashboard_models.dart';

class PropertyDetailsPage extends StatefulWidget {
  final PropertyModel property;
  final bool isGuest;

  const PropertyDetailsPage({
    super.key,
    required this.property,
    this.isGuest = false,
  });

  @override
  State<PropertyDetailsPage> createState() => _PropertyDetailsPageState();
}

class _PropertyDetailsPageState extends State<PropertyDetailsPage> {
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;
  Timer? _guestMediaAutoSlideTimer;
  late PropertyModel _property;

  @override
  void initState() {
    super.initState();
    _property = widget.property;
    if (widget.isGuest) {
      _guestMediaAutoSlideTimer = Timer.periodic(
        const Duration(seconds: 6),
        (_) => _advanceGuestMedia(),
      );
    }
    _fetchFreshProperty();
  }

  void _advanceGuestMedia() {
    final mediaCount = _property.images.length;
    if (!mounted || mediaCount < 2 || !_pageController.hasClients) return;

    final currentPage = _pageController.page?.round() ?? _currentImageIndex;
    _pageController.animateToPage(
      (currentPage + 1) % mediaCount,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _fetchFreshProperty() async {
    try {
      final repo = PropertyRepository(getIt<ApiClient>());
      final fullProp = await repo.getPropertyById(widget.property.id);
      if (mounted) {
        setState(() {
          _property = fullProp.toDashboardProperty();
        });
      }
    } catch (_) {
      // Gracefully continue using widget.property
    }
  }

  @override
  void dispose() {
    _guestMediaAutoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String? rawPhone) async {
    final phone = rawPhone?.replaceAll(RegExp(r'\s+'), '');
    if (phone == null || phone.isEmpty) {
      _showToast('Contact number is not available.');
      return;
    }
    final uri = Uri.parse('tel:$phone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      _showToast('Could not open phone dialer: $e');
    }
  }

  Future<void> _openWhatsApp(String? rawPhone, String propertyName) async {
    if (rawPhone == null || rawPhone.isEmpty) {
      _showToast('WhatsApp number is not available.');
      return;
    }

    // Keep digits and leading plus
    var cleanPhone = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleanPhone.startsWith('+')) {
      cleanPhone = cleanPhone.substring(1);
    }

    final message = Uri.encodeComponent(
      'Hello, I am interested in inquiring about "$propertyName". Can you please share more details?',
    );

    final universalUrl = Uri.parse('https://wa.me/$cleanPhone?text=$message');
    final nativeUrl =
        Uri.parse('whatsapp://send?phone=$cleanPhone&text=$message');

    try {
      if (await canLaunchUrl(nativeUrl)) {
        await launchUrl(nativeUrl);
      } else if (await canLaunchUrl(universalUrl)) {
        await launchUrl(universalUrl, mode: LaunchMode.externalApplication);
      } else {
        _showToast(
            'Could not open WhatsApp. Please ensure WhatsApp is installed.');
      }
    } catch (e) {
      _showToast('Error opening WhatsApp: $e');
    }
  }

  Future<void> _promptGuestLogin() async {
    final shouldLogin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Login required'),
        content: const Text('Please log in to send a property enquiry.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log in'),
          ),
        ],
      ),
    );
    if (shouldLogin != true || !mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openFullScreenGallery(int initialIndex) {
    if (_property.images.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _FullScreenImageViewer(
          images: _property.images,
          initialIndex: initialIndex,
          title: widget.property.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final property = _property;
    final images = property.images;
    final theme = Theme.of(context);
    final hasImages = images.isNotEmpty;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with Image Carousel
          SliverAppBar(
            expandedHeight: 330,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImages)
                    PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentImageIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        final mediaUrl = images[index];
                        return GestureDetector(
                          onTap: () => _openFullScreenGallery(index),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (isRepairVideoMedia(mediaUrl))
                                RepairVideoPlayer(
                                  key: ValueKey(mediaUrl),
                                  source: mediaUrl,
                                  fit: BoxFit.cover,
                                )
                              else
                                Image.network(
                                  mediaUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.grey.shade300,
                                      child: const Center(
                                        child: Icon(Icons.broken_image,
                                            size: 70, color: Colors.grey),
                                      ),
                                    );
                                  },
                                ),
                              // Subtle bottom gradient for readability
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                height: 80,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.6),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  else
                    Container(
                      color: Colors.grey.shade300,
                      child: const Center(
                        child: Icon(Icons.home, size: 80, color: Colors.grey),
                      ),
                    ),

                  // Carousel Indicators & Counter Pill
                  if (hasImages && images.length > 1) ...[
                    // Number Badge (e.g. 1/3)
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${_currentImageIndex + 1} / ${images.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    // Dot Indicators
                    Positioned(
                      bottom: 18,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          images.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _currentImageIndex == index ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _currentImageIndex == index
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.9),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new,
                      size: 18, color: Colors.black),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              if (hasImages)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.9),
                    child: IconButton(
                      icon: const Icon(Icons.fullscreen, color: Colors.black),
                      tooltip: 'View Fullscreen',
                      onPressed: () =>
                          _openFullScreenGallery(_currentImageIndex),
                    ),
                  ),
                ),
            ],
          ),

          // Details Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status & Property Type Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: property.isAvailable
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: property.isAvailable
                                ? Colors.green.shade300
                                : Colors.red.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              property.isAvailable
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              size: 14,
                              color: property.isAvailable
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              property.isAvailable
                                  ? 'Available Now'
                                  : 'Currently Booked',
                              style: TextStyle(
                                color: property.isAvailable
                                    ? Colors.green.shade800
                                    : Colors.red.shade800,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          property.type.toUpperCase(),
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Property Name
                  Text(
                    property.name,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Location
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on_outlined,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          property.locationLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildPropertyFact(
                          context,
                          icon: Icons.apartment_rounded,
                          label: 'Floors',
                          value: '${property.floorCount}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildPropertyFact(
                          context,
                          icon: Icons.meeting_room_outlined,
                          label: 'Rooms',
                          value: '${property.roomCount}',
                        ),
                      ),
                    ],
                  ),

                  // Thumbnails row if multiple images exist
                  if (hasImages && images.length > 1) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final isSelected = _currentImageIndex == index;
                          return GestureDetector(
                            onTap: () {
                              _pageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: RepairMediaThumbnail(
                                  source: images[index],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  if (!widget.isGuest) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 20),
                    Text(
                      'Direct Enquiry with Manager',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Reach out to our property administrator for instant viewing or queries.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: theme.colorScheme.primary
                                    .withValues(alpha: 0.12),
                                child: Icon(Icons.person,
                                    color: theme.colorScheme.primary, size: 26),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      property.managerName?.isNotEmpty == true
                                          ? property.managerName!
                                          : 'Property Administrator',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      property.managerPhone?.isNotEmpty == true
                                          ? property.managerPhone!
                                          : 'Contact available via buttons',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _makePhoneCall(
                                    property.managerPhone ?? '+974 5555 1234',
                                  ),
                                  icon: const Icon(Icons.phone, size: 18),
                                  label: const Text('Call'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E88E5),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _openWhatsApp(
                                    property.managerPhone ?? '+974 5555 1234',
                                    property.name,
                                  ),
                                  icon: const Icon(Icons.chat_bubble_rounded,
                                      size: 18),
                                  label: const Text('WhatsApp'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF25D366),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 20),

                  // Description
                  Text(
                    'About Property',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A well-maintained ${property.type.toLowerCase()} offering modern living standards, convenient connectivity, and comprehensive property management support.',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(height: 1.5, color: Colors.grey.shade800),
                  ),

                  const SizedBox(height: 24),

                  // Amenities & Features
                  _buildAmenitiesSection(context, property),

                  // Available Rooms section (from real backend rooms or fallback)
                  if (property.rooms.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(
                      'Configured Rooms (${property.rooms.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 80,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: property.rooms.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final room = property.rooms[index];
                          final isVacant =
                              room.status?.toLowerCase() == 'vacant' ||
                                  room.status == null;
                          return Container(
                            width: 130,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isVacant
                                  ? Colors.blue.shade50
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isVacant
                                    ? Colors.blue.shade200
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Room ${room.number}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  room.type ??
                                      (isVacant ? 'Vacant' : 'Occupied'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isVacant
                                        ? Colors.blue.shade800
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ],
      ),

      // Bottom Bar with Inquire Action (responsive & overflow-safe)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              // Natural width column for Rent (avoids pushing action buttons off-screen)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estimated Rent',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                  Text(
                    property.priceLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(
                    '/ month',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              // Action buttons take remaining width without overflowing
              Expanded(
                child: widget.isGuest
                    ? ElevatedButton.icon(
                        onPressed: _promptGuestLogin,
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 18),
                        label: const Text(
                          'Enquire',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: BorderSide(
                                    color: theme.colorScheme.primary),
                              ),
                              onPressed: () {
                                PropertyEnquiryModal.show(
                                  context,
                                  propertyId: property.id,
                                  propertyName: property.name,
                                  propertyLocation: property.address,
                                  propertyImage: property.images.isNotEmpty
                                      ? property.images.first
                                      : null,
                                );
                              },
                              child: Text(
                                'Enquire',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.chat_bubble_rounded,
                                  size: 16),
                              label: const Text(
                                'WhatsApp',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              onPressed: () => _openWhatsApp(
                                property.managerPhone ?? '+974 5555 1234',
                                property.name,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmenitiesSection(BuildContext context, PropertyModel property) {
    final theme = Theme.of(context);
    final amenities = property.amenities;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Amenities & Features',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (amenities.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${amenities.length} available',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (amenities.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.grey.shade500),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No amenities specifically listed. Contact the property manager for detailed facility information.',
                    style:
                        TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: amenities.map((amenity) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getAmenityIcon(amenity),
                      size: 17,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      amenity,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildPropertyFact(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getAmenityIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('wifi') || lower.contains('internet')) {
      return Icons.wifi_rounded;
    } else if (lower.contains('pool')) {
      return Icons.pool_rounded;
    } else if (lower.contains('gym') || lower.contains('fitness')) {
      return Icons.fitness_center_rounded;
    } else if (lower.contains('park')) {
      return Icons.local_parking_rounded;
    } else if (lower.contains('secur') || lower.contains('cctv')) {
      return Icons.security_rounded;
    } else if (lower.contains('lift') || lower.contains('elevator')) {
      return Icons.elevator_rounded;
    } else if (lower.contains('ac') ||
        lower.contains('air') ||
        lower.contains('cool')) {
      return Icons.ac_unit_rounded;
    } else if (lower.contains('power') ||
        lower.contains('backup') ||
        lower.contains('generator')) {
      return Icons.bolt_rounded;
    } else if (lower.contains('clean') || lower.contains('maid')) {
      return Icons.cleaning_services_rounded;
    } else if (lower.contains('laundr') || lower.contains('wash')) {
      return Icons.local_laundry_service_rounded;
    } else if (lower.contains('balcon') ||
        lower.contains('terrace') ||
        lower.contains('garden')) {
      return Icons.balcony_outlined;
    } else if (lower.contains('waste') || lower.contains('trash')) {
      return Icons.delete_outline;
    } else if (lower.contains('bath')) {
      return Icons.bathtub_outlined;
    } else if (lower.contains('tv')) {
      return Icons.tv_rounded;
    } else if (lower.contains('wardrobe') || lower.contains('closet')) {
      return Icons.checkroom_rounded;
    } else if (lower.contains('fridge') || lower.contains('kitchen')) {
      return Icons.kitchen_rounded;
    } else if (lower.contains('water')) {
      return Icons.water_drop_outlined;
    }
    return Icons.check_circle_outline_rounded;
  }
}

/// Fullscreen zoomable image viewer for inspecting property images
class _FullScreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String title;

  const _FullScreenImageViewer({
    required this.images,
    required this.initialIndex,
    required this.title,
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${widget.title} (${_currentIndex + 1}/${widget.images.length})',
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final mediaUrl = widget.images[index];
          if (isRepairVideoMedia(mediaUrl)) {
            return RepairVideoPlayer(
              key: ValueKey(mediaUrl),
              source: mediaUrl,
              fit: BoxFit.cover,
            );
          }
          return InteractiveViewer(
            minScale: 0.8,
            maxScale: 3.5,
            child: Center(
              child: Image.network(
                mediaUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image,
                  color: Colors.white54,
                  size: 60,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
