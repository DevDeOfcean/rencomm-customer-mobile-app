import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/di/injection_container.dart';
import '../../core/models/property_model.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/property_repository.dart';
import '../widgets/category_chip.dart';
import '../widgets/property_card.dart';
import '../widgets/property_enquiry_modal.dart';
import '../widgets/property_filter_modal.dart';
import 'property_details_page.dart';

class PropertySearchPage extends StatefulWidget {
  final String? initialCategory;
  final String? initialQuery;
  final bool isGuest;

  const PropertySearchPage({
    super.key,
    this.initialCategory,
    this.initialQuery,
    this.isGuest = false,
  });

  @override
  State<PropertySearchPage> createState() => _PropertySearchPageState();
}

class _PropertySearchPageState extends State<PropertySearchPage> {
  late final TextEditingController _searchController;
  late final PropertyRepository _propertyRepository;
  Timer? _debounceTimer;

  bool _isLoading = true;
  String? _errorMessage;
  List<PropertyModel> _allFetchedProperties = [];
  List<PropertyModel> _displayedProperties = [];

  late PropertyFilterCriteria _filterCriteria;

  final List<Map<String, dynamic>> _quickCategories = [
    {'label': 'All', 'icon': Icons.category_rounded},
    {'label': 'Apartment', 'icon': Icons.apartment_rounded},
    {'label': 'Villa', 'icon': Icons.villa_rounded},
    {'label': 'Studio', 'icon': Icons.meeting_room_rounded},
    {'label': 'Office', 'icon': Icons.business_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _propertyRepository = PropertyRepository(getIt<ApiClient>());
    _searchController = TextEditingController(text: widget.initialQuery ?? '');

    _filterCriteria = PropertyFilterCriteria(
      category: widget.initialCategory ?? 'All',
    );

    _fetchProperties();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      _fetchProperties();
    });
    setState(() {}); // Update clear button visibility
  }

  Future<void> _fetchProperties() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final query = _searchController.text.trim();
      final category = _filterCriteria.category;

      final res = await _propertyRepository.getProperties(
        page: 1,
        limit: 100,
        search: query.isNotEmpty ? query : null,
        type: category != 'All' ? category : null,
        vacantOnly: _filterCriteria.vacantOnly,
      );

      if (mounted) {
        _allFetchedProperties = res.data;
        _applyClientFiltersAndSort();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  void _applyClientFiltersAndSort() {
    List<PropertyModel> list = List.from(_allFetchedProperties);

    // Filter by price range
    list = list.where((p) {
      double estimatedPrice = 2500;
      final typeUpper = p.type.toUpperCase();
      if (typeUpper == 'VILLA') {
        estimatedPrice = 12000;
      } else if (typeUpper == 'STUDIO') {
        estimatedPrice = 1800;
      } else if (typeUpper == 'OFFICE') {
        estimatedPrice = 4500;
      }

      if (_filterCriteria.priceRange.start > 0 &&
          estimatedPrice < _filterCriteria.priceRange.start) {
        return false;
      }
      if (_filterCriteria.priceRange.end < 30000 &&
          estimatedPrice > _filterCriteria.priceRange.end) {
        return false;
      }

      // Filter by availability if not already filtered by backend
      if (_filterCriteria.vacantOnly == true && !p.isAvailable) {
        return false;
      } else if (_filterCriteria.vacantOnly == false && p.isAvailable) {
        return false;
      }

      return true;
    }).toList();

    // Sort order
    switch (_filterCriteria.sortBy) {
      case 'price_asc':
        list.sort((a, b) => _getPriceNumber(a).compareTo(_getPriceNumber(b)));
        break;
      case 'price_desc':
        list.sort((a, b) => _getPriceNumber(b).compareTo(_getPriceNumber(a)));
        break;
      case 'name_asc':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case 'recommended':
      default:
        // Keep backend order (newest first)
        break;
    }

    setState(() {
      _displayedProperties = list;
      _isLoading = false;
    });
  }

  double _getPriceNumber(PropertyModel p) {
    final typeUpper = p.type.toUpperCase();
    if (typeUpper == 'VILLA') return 12000;
    if (typeUpper == 'OFFICE') return 4500;
    if (typeUpper == 'STUDIO') return 1800;
    return 2500;
  }

  void _openFilterModal() {
    PropertyFilterModal.show(
      context,
      currentCriteria: _filterCriteria,
      onApply: (newCriteria) {
        final categoryChanged = _filterCriteria.category != newCriteria.category;
        final vacantChanged = _filterCriteria.vacantOnly != newCriteria.vacantOnly;

        setState(() {
          _filterCriteria = newCriteria;
        });

        if (categoryChanged || vacantChanged) {
          // Re-fetch from backend with updated category/vacancy
          _fetchProperties();
        } else {
          // Re-apply client price and sort
          _applyClientFiltersAndSort();
        }
      },
    );
  }

  void _selectQuickCategory(String category) {
    if (_filterCriteria.category == category) return;

    setState(() {
      _filterCriteria = _filterCriteria.copyWith(category: category);
    });
    _fetchProperties();
  }

  void _openEnquiryForProperty(PropertyModel property) {
    PropertyEnquiryModal.show(
      context,
      propertyId: property.id,
      propertyName: property.name,
      propertyLocation: property.address,
      propertyImage: property.images.isNotEmpty ? property.images.first : null,
    );
  }

  Future<void> _makePhoneCall(String? rawPhone) async {
    final phone = rawPhone?.replaceAll(RegExp(r'\s+'), '');
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact number is not available.')),
      );
      return;
    }
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String? rawPhone, String propertyName) async {
    if (rawPhone == null || rawPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp contact is not available.')),
      );
      return;
    }
    var cleanPhone = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleanPhone.startsWith('+')) cleanPhone = cleanPhone.substring(1);
    final message = Uri.encodeComponent(
      'Hello, I am interested in inquiring about "$propertyName". Can you please share more details?',
    );
    final uri = Uri.parse('https://wa.me/$cleanPhone?text=$message');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showContactAdminModal(PropertyModel property) {
    final phone = property.managerPhone ?? '+974 5555 1234';
    final name = property.managerName ?? 'Property Admin';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_in_talk_rounded,
                      color: AppTheme.primaryBlue,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Contact Property Admin',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Inquire directly about "${property.name}"',
                  style: GoogleFonts.inter(fontSize: 13, color: AppTheme.gray600),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.gray50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.gray200),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.12),
                        child: const Icon(Icons.person, color: AppTheme.primaryBlue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              phone,
                              style: GoogleFonts.inter(
                                  fontSize: 13, color: AppTheme.gray600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('Call Admin'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                              color: Theme.of(context).colorScheme.primary),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _makePhoneCall(phone);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: const Text('WhatsApp'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openWhatsApp(phone, property.name);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeFilterCount = _filterCriteria.activeFilterCount;
    final hasActiveFilters = _filterCriteria.hasActiveFilters;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(
          widget.isGuest ? 'Explore Properties' : 'Find Properties',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.gray900,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _fetchProperties,
          ),
        ],
      ),
      body: Column(
        children: [
          // Top Search Bar & Filter Button
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.gray100,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.gray200),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      style: GoogleFonts.inter(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Search by property name, area...',
                        hintStyle: GoogleFonts.inter(
                          color: AppTheme.gray400,
                          fontSize: 14,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppTheme.gray500, size: 22),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                color: AppTheme.gray500,
                                onPressed: () {
                                  _searchController.clear();
                                  _fetchProperties();
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Filter Modal Trigger with Badge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    InkWell(
                      onTap: _openFilterModal,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: activeFilterCount > 0
                              ? AppTheme.primaryBlue
                              : AppTheme.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: activeFilterCount > 0
                                ? AppTheme.primaryBlue
                                : AppTheme.primaryBlue.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          color: activeFilterCount > 0 ? Colors.white : AppTheme.primaryBlue,
                          size: 22,
                        ),
                      ),
                    ),
                    if (activeFilterCount > 0)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: AppTheme.errorColor,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                          child: Text(
                            '$activeFilterCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              height: 1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Horizontal Quick Category Pills
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: _quickCategories.map((cat) {
                  final label = cat['label'] as String;
                  final isSelected =
                      _filterCriteria.category.toLowerCase() == label.toLowerCase();
                  return CategoryChip(
                    label: label,
                    icon: cat['icon'] as IconData,
                    isSelected: isSelected,
                    onTap: () => _selectQuickCategory(label),
                  );
                }).toList(),
              ),
            ),
          ),

          // Active Filter Chips (if any)
          if (hasActiveFilters)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (_filterCriteria.category != 'All')
                      _buildActiveFilterChip(
                        'Category: ${_filterCriteria.category}',
                        onRemove: () => _selectQuickCategory('All'),
                      ),
                    if (_filterCriteria.vacantOnly != null)
                      _buildActiveFilterChip(
                        _filterCriteria.vacantOnly == true
                            ? 'Available Only'
                            : 'Booked Only',
                        onRemove: () {
                          setState(() {
                            _filterCriteria = _filterCriteria.copyWith(clearVacantOnly: true);
                          });
                          _fetchProperties();
                        },
                      ),
                    if (_filterCriteria.priceRange.start > 0 ||
                        _filterCriteria.priceRange.end < 30000)
                      _buildActiveFilterChip(
                        'AED ${_filterCriteria.priceRange.start.toInt()} - ${_filterCriteria.priceRange.end >= 30000 ? "30k+" : _filterCriteria.priceRange.end.toInt().toString()}',
                        onRemove: () {
                          setState(() {
                            _filterCriteria = _filterCriteria.copyWith(
                              priceRange: const RangeValues(0, 30000),
                            );
                          });
                          _applyClientFiltersAndSort();
                        },
                      ),
                    if (_filterCriteria.sortBy != 'recommended')
                      _buildActiveFilterChip(
                        'Sort: ${_filterCriteria.sortBy.replaceAll("_", " ").toUpperCase()}',
                        onRemove: () {
                          setState(() {
                            _filterCriteria = _filterCriteria.copyWith(sortBy: 'recommended');
                          });
                          _applyClientFiltersAndSort();
                        },
                      ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _filterCriteria = const PropertyFilterCriteria();
                        });
                        _fetchProperties();
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          'Clear all',
                          style: GoogleFonts.inter(
                            color: AppTheme.errorColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const Divider(height: 1),

          // Result Count Summary Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isLoading
                      ? 'Searching properties...'
                      : '${_displayedProperties.length} ${_displayedProperties.length == 1 ? "property" : "properties"} found',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppTheme.gray800,
                  ),
                ),
                if (!_isLoading && _displayedProperties.isNotEmpty)
                  Text(
                    'Sorted by ${_filterCriteria.sortBy == "price_asc" ? "Lowest Price" : _filterCriteria.sortBy == "price_desc" ? "Highest Price" : _filterCriteria.sortBy == "name_asc" ? "Name" : "Newest"}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppTheme.gray500,
                    ),
                  ),
              ],
            ),
          ),

          // Main Content: Loading, Error, Empty, or List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.cloud_off_rounded,
                                  size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(color: AppTheme.errorColor),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _fetchProperties,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Try Again'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _displayedProperties.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.search_off_rounded,
                                    size: 60,
                                    color: AppTheme.primaryBlue,
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'No Properties Found',
                                    style: GoogleFonts.inter(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.gray900,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'We couldn\'t find any properties matching your current search criteria.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: AppTheme.gray600,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryBlue,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _filterCriteria = const PropertyFilterCriteria();
                                      });
                                      _fetchProperties();
                                    },
                                    child: const Text('Reset All Filters'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _fetchProperties,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _displayedProperties.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final property = _displayedProperties[index];
                                final hasImages = property.images.isNotEmpty;
                                final imageUrl = hasImages
                                    ? property.images.first
                                    : 'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267';

                                return PropertyCard(
                                  imageUrl: imageUrl,
                                  name: property.name,
                                  location: property.address ?? 'Prime Location, Dubai',
                                  price: property.displayPrice,
                                  rating: 4.9,
                                  isAvailable: property.isAvailable,
                                  actionLabel: widget.isGuest ? 'Contact Admin' : 'Enquire',
                                  actionIcon: widget.isGuest
                                      ? Icons.phone_in_talk_rounded
                                      : Icons.chat_bubble_outline_rounded,
                                  onEnquire: () {
                                    if (widget.isGuest) {
                                      _showContactAdminModal(property);
                                    } else {
                                      _openEnquiryForProperty(property);
                                    }
                                  },
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PropertyDetailsPage(
                                          property: property.toDashboardProperty(),
                                          isGuest: widget.isGuest,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterChip(String label, {required VoidCallback onRemove}) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            child: const Icon(Icons.close_rounded, size: 14, color: AppTheme.primaryBlue),
          ),
        ],
      ),
    );
  }
}
