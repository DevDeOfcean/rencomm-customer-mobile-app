import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';

class PropertyFilterCriteria {
  final String category; // 'All', 'Apartment', 'Villa', 'Studio', 'Office'
  final bool?
      vacantOnly; // null = all, true = vacant/available only, false = booked
  final RangeValues priceRange;
  final String sortBy; // 'recommended', 'price_asc', 'price_desc', 'name_asc'

  const PropertyFilterCriteria({
    this.category = 'All',
    this.vacantOnly,
    this.priceRange = const RangeValues(0, 30000),
    this.sortBy = 'recommended',
  });

  bool get hasActiveFilters =>
      category != 'All' ||
      vacantOnly != null ||
      priceRange.start > 0 ||
      priceRange.end < 30000 ||
      sortBy != 'recommended';

  int get activeFilterCount {
    int count = 0;
    if (category != 'All') count++;
    if (vacantOnly != null) count++;
    if (priceRange.start > 0 || priceRange.end < 30000) count++;
    if (sortBy != 'recommended') count++;
    return count;
  }

  PropertyFilterCriteria copyWith({
    String? category,
    bool? vacantOnly,
    bool clearVacantOnly = false,
    RangeValues? priceRange,
    String? sortBy,
  }) {
    return PropertyFilterCriteria(
      category: category ?? this.category,
      vacantOnly: clearVacantOnly ? null : (vacantOnly ?? this.vacantOnly),
      priceRange: priceRange ?? this.priceRange,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

class PropertyFilterModal extends StatefulWidget {
  final PropertyFilterCriteria initialCriteria;
  final Function(PropertyFilterCriteria) onApply;

  const PropertyFilterModal({
    super.key,
    required this.initialCriteria,
    required this.onApply,
  });

  static Future<PropertyFilterCriteria?> show(
    BuildContext context, {
    required PropertyFilterCriteria currentCriteria,
    required Function(PropertyFilterCriteria) onApply,
  }) {
    return showModalBottomSheet<PropertyFilterCriteria>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PropertyFilterModal(
        initialCriteria: currentCriteria,
        onApply: onApply,
      ),
    );
  }

  @override
  State<PropertyFilterModal> createState() => _PropertyFilterModalState();
}

class _PropertyFilterModalState extends State<PropertyFilterModal> {
  late String _selectedCategory;
  late bool? _vacantOnly;
  late RangeValues _priceRange;
  late String _sortBy;

  final List<Map<String, dynamic>> _categories = [
    {'label': 'All', 'icon': Icons.category_rounded},
    {'label': 'Apartment', 'icon': Icons.apartment_rounded},
    {'label': 'Villa', 'icon': Icons.villa_rounded},
    {'label': 'Studio', 'icon': Icons.meeting_room_rounded},
    {'label': 'Office', 'icon': Icons.business_rounded},
  ];

  final List<Map<String, String>> _sortOptions = [
    {'id': 'recommended', 'label': 'Recommended'},
    {'id': 'price_asc', 'label': 'Price: Low to High'},
    {'id': 'price_desc', 'label': 'Price: High to Low'},
    {'id': 'name_asc', 'label': 'Name: A - Z'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCriteria.category;
    _vacantOnly = widget.initialCriteria.vacantOnly;
    _priceRange = widget.initialCriteria.priceRange;
    _sortBy = widget.initialCriteria.sortBy;
  }

  void _resetFilters() {
    setState(() {
      _selectedCategory = 'All';
      _vacantOnly = null;
      _priceRange = const RangeValues(0, 30000);
      _sortBy = 'recommended';
    });
  }

  void _applyFilters() {
    final criteria = PropertyFilterCriteria(
      category: _selectedCategory,
      vacantOnly: _vacantOnly,
      priceRange: _priceRange,
      sortBy: _sortBy,
    );
    widget.onApply(criteria);
    Navigator.pop(context, criteria);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle & Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
              child: Column(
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
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.tune_rounded,
                              color: AppTheme.primaryBlue, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Filter Properties',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.gray900,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: _resetFilters,
                        child: Text(
                          'Reset',
                          style: GoogleFonts.inter(
                            color: AppTheme.errorColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Scrollable Filter Options
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Property Type
                    _buildSectionTitle('Property Type'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((cat) {
                        final isSelected = _selectedCategory.toLowerCase() ==
                            cat['label'].toString().toLowerCase();
                        return ChoiceChip(
                          avatar: Icon(
                            cat['icon'] as IconData,
                            size: 15,
                            color: isSelected ? Colors.white : AppTheme.gray700,
                          ),
                          label: Text(cat['label'] as String),
                          labelPadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = cat['label'] as String;
                            });
                          },
                          selectedColor: AppTheme.primaryBlue,
                          backgroundColor: AppTheme.gray100,
                          labelStyle: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected ? Colors.white : AppTheme.gray800,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.primaryBlue
                                  : Colors.transparent,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // 2. Availability Status
                    _buildSectionTitle('Availability'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSelectableTile(
                            label: 'All Units',
                            subtitle: 'Show all',
                            isSelected: _vacantOnly == null,
                            icon: Icons.all_inclusive_rounded,
                            onTap: () => setState(() => _vacantOnly = null),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSelectableTile(
                            label: 'Available',
                            subtitle: 'Vacant only',
                            isSelected: _vacantOnly == true,
                            icon: Icons.check_circle_outline_rounded,
                            activeColor: AppTheme.successColor,
                            onTap: () => setState(() => _vacantOnly = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSelectableTile(
                            label: 'Booked',
                            subtitle: 'Occupied',
                            isSelected: _vacantOnly == false,
                            icon: Icons.lock_outline_rounded,
                            activeColor: AppTheme.warningColor,
                            onTap: () => setState(() => _vacantOnly = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 3. Price Range (Rent)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Monthly Rent Range'),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'AED ${_priceRange.start.toInt()} - ${_priceRange.end >= 30000 ? "30k+" : _priceRange.end.toInt().toString()}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    RangeSlider(
                      values: _priceRange,
                      min: 0,
                      max: 30000,
                      divisions: 30,
                      activeColor: AppTheme.primaryBlue,
                      inactiveColor: AppTheme.gray200,
                      labels: RangeLabels(
                        'AED ${_priceRange.start.toInt()}',
                        _priceRange.end >= 30000
                            ? 'AED 30,000+'
                            : 'AED ${_priceRange.end.toInt()}',
                      ),
                      onChanged: (values) {
                        setState(() {
                          _priceRange = values;
                        });
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('AED 0',
                            style: GoogleFonts.inter(
                                fontSize: 12, color: AppTheme.gray500)),
                        Text('AED 15,000',
                            style: GoogleFonts.inter(
                                fontSize: 12, color: AppTheme.gray500)),
                        Text('AED 30,000+',
                            style: GoogleFonts.inter(
                                fontSize: 12, color: AppTheme.gray500)),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 4. Sort By
                    _buildSectionTitle('Sort By'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _sortOptions.map((opt) {
                        final isSelected = _sortBy == opt['id'];
                        return ChoiceChip(
                          label: Text(opt['label']!),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _sortBy = opt['id']!;
                            });
                          },
                          selectedColor: AppTheme.primaryBlue,
                          backgroundColor: AppTheme.gray100,
                          labelStyle: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected ? Colors.white : AppTheme.gray800,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.primaryBlue
                                  : Colors.transparent,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Bottom Actions Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.gray700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _applyFilters,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Apply Filters',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: AppTheme.gray800,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildSelectableTile({
    required String label,
    required String subtitle,
    required bool isSelected,
    required IconData icon,
    required VoidCallback onTap,
    Color activeColor = AppTheme.primaryBlue,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color:
              isSelected ? activeColor.withValues(alpha: 0.1) : AppTheme.gray50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? activeColor : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? activeColor : AppTheme.gray500,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeColor : AppTheme.gray800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: isSelected
                    ? activeColor.withValues(alpha: 0.8)
                    : AppTheme.gray500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
