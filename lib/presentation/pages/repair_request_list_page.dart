import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/di/injection_container.dart';
import '../../core/network/api_client.dart';
import '../../data/models/repair_request_model.dart';
import '../../data/repositories/repair_repository.dart';
import 'create_repair_request_page.dart';
import 'repair_request_details_page.dart';

class RepairRequestListPage extends StatefulWidget {
  final String? tenantId;

  const RepairRequestListPage({super.key, this.tenantId});

  @override
  State<RepairRequestListPage> createState() => _RepairRequestListPageState();
}

class _RepairRequestListPageState extends State<RepairRequestListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<RepairRequestModel> _repairs = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _filterOptions = [
    'All',
    'Pending',
    'Reopened',
    'Timed Out',
    'In Progress',
    'Resolved',
    'Rejected',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadRepairs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRepairs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = RepairRepository(getIt<ApiClient>());
      final list = await repo.getRepairs(tenantId: widget.tenantId);
      if (mounted) {
        setState(() {
          _repairs
            ..clear()
            ..addAll(list);
          _isLoading = false;
        });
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

  int get _repairsCount => _repairs.where((r) => !r.isExtraService).length;
  int get _extrasCount => _repairs.where((r) => r.isExtraService).length;

  List<RepairRequestModel> get _allRepairsForTab {
    final isExtrasTab = _tabController.index == 1;
    return _repairs
        .where((r) => isExtrasTab ? r.isExtraService : !r.isExtraService)
        .toList();
  }

  List<RepairRequestModel> get _filteredRepairs {
    return _allRepairsForTab.where((r) {
      // Status filter
      final statusMatch = _selectedFilter == 'All' ||
          r.status.toLowerCase() == _selectedFilter.toLowerCase();

      // Search query
      final q = _searchQuery.trim().toLowerCase();
      final queryMatch = q.isEmpty ||
          r.ticket.toLowerCase().contains(q) ||
          r.category.toLowerCase().contains(q) ||
          r.department.toLowerCase().contains(q) ||
          (r.propertyName?.toLowerCase().contains(q) ?? false) ||
          (r.roomNumber?.toLowerCase().contains(q) ?? false);

      return statusMatch && queryMatch;
    }).toList();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return Colors.green;
      case 'in progress':
        return Colors.blue;
      case 'reopened':
        return Colors.teal;
      case 'rejected':
      case 'cancelled':
      case 'timed out':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'emergency':
      case 'high':
      case 'critical':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
      default:
        return Colors.blue;
    }
  }

  IconData _getDepartmentIcon(String department, [String category = '']) {
    final dept = department.toLowerCase();
    final cat = category.toLowerCase();

    // Extra Services
    if (dept.contains('clean') ||
        cat.contains('clean') ||
        dept.contains('housekeeping')) {
      return Icons.cleaning_services_outlined;
    }
    if (dept.contains('laundry') ||
        cat.contains('laundry') ||
        cat.contains('iron') ||
        cat.contains('wash')) {
      return Icons.local_laundry_service_outlined;
    }
    if (dept.contains('pest') ||
        cat.contains('pest') ||
        cat.contains('insect') ||
        cat.contains('rodent')) {
      return Icons.pest_control_outlined;
    }
    if (dept.contains('waste') ||
        cat.contains('waste') ||
        cat.contains('trash') ||
        cat.contains('garbage')) {
      return Icons.delete_outline_rounded;
    }
    if (dept.contains('gas') ||
        cat.contains('gas') ||
        cat.contains('cylinder')) {
      return Icons.local_fire_department_outlined;
    }
    if (dept.contains('car') || cat.contains('vehicle')) {
      return Icons.local_car_wash_outlined;
    }

    // Repairs
    if (dept.contains('plumb')) return Icons.plumbing_rounded;
    if (dept.contains('electr')) return Icons.bolt_rounded;
    if (dept.contains('hvac') || dept.contains('ac') || dept.contains('air')) {
      return Icons.ac_unit_rounded;
    }
    if (dept.contains('carpent') ||
        dept.contains('door') ||
        dept.contains('lock') ||
        dept.contains('window')) {
      return Icons.carpenter_rounded;
    }
    if (dept.contains('paint') || dept.contains('wall'))
      return Icons.format_paint_rounded;
    if (dept.contains('appliance')) return Icons.kitchen_rounded;
    return Icons.build_rounded;
  }

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredRepairs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Services'),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: Theme.of(context).colorScheme.primary,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Colors.grey.shade600,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.handyman_outlined, size: 17),
                      const SizedBox(width: 6),
                      Text('Repairs ($_repairsCount)'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cleaning_services_outlined, size: 17),
                      const SizedBox(width: 6),
                      Text('Extras ($_extrasCount)'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadRepairs,
        child: Column(
          children: [
            // Search Bar & Filter Chips
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              color: Theme.of(context).cardColor,
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: _tabController.index == 1
                          ? 'Search extras by ticket, service, room...'
                          : 'Search repairs by ticket, category, room...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filterOptions.map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(filter),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedFilter = filter;
                                });
                              }
                            },
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey.shade700,
                            ),
                            selectedColor:
                                Theme.of(context).colorScheme.primary,
                            backgroundColor: Colors.grey.shade100,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _tabController.index == 1
                          ? 'Extra Services ($_extrasCount)'
                          : 'Repair Tickets ($_repairsCount)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh services',
                    onPressed: _loadRepairs,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 48,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.red),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: _loadRepairs,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Try Again'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : list.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(32.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _tabController.index == 1
                                          ? Icons.cleaning_services_outlined
                                          : Icons.handyman_outlined,
                                      size: 72,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _searchQuery.isNotEmpty ||
                                              _selectedFilter != 'All'
                                          ? 'No matching requests'
                                          : (_tabController.index == 1
                                              ? 'No extra services requested'
                                              : 'No repair requests reported'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _searchQuery.isNotEmpty ||
                                              _selectedFilter != 'All'
                                          ? 'Try adjusting your search query or filter.'
                                          : (_tabController.index == 1
                                              ? 'Need house cleaning, laundry, or pest control? Request an extra service.'
                                              : 'Have an issue with plumbing, AC, or electricals in your unit? Report a repair.'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (_searchQuery.isEmpty &&
                                        _selectedFilter == 'All') ...[
                                      const SizedBox(height: 20),
                                      ElevatedButton.icon(
                                        onPressed: () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  CreateRepairRequestPage(
                                                tenantId: widget.tenantId,
                                                initialServiceType:
                                                    _tabController.index == 1
                                                        ? 'Extras'
                                                        : 'Repairs',
                                              ),
                                            ),
                                          );
                                          _loadRepairs();
                                        },
                                        icon: const Icon(Icons.add),
                                        label: Text(
                                          _tabController.index == 1
                                              ? 'Request Extra Service'
                                              : 'Report a Repair',
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              itemCount: list.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final repair = list[index];
                                final statusColor =
                                    _getStatusColor(repair.status);
                                final priorityColor =
                                    _getPriorityColor(repair.priority);

                                return Card(
                                  margin: EdgeInsets.zero,
                                  elevation: 1,
                                  shadowColor:
                                      Colors.black.withValues(alpha: 0.04),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: BorderSide(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              RepairRequestDetailsPage(
                                                  repair: repair),
                                        ),
                                      );
                                      _loadRepairs();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Top Row: Ticket Number, Service Type Pill, & Status Chip
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    _getDepartmentIcon(
                                                        repair.department,
                                                        repair.category),
                                                    size: 20,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .primary,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    repair.ticket,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2.5,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: repair
                                                              .isExtraService
                                                          ? Colors
                                                              .purple.shade50
                                                          : Colors.blue.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                      border: Border.all(
                                                        color:
                                                            repair.isExtraService
                                                                ? Colors.purple
                                                                    .shade200
                                                                : Colors.blue
                                                                    .shade200,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          repair.isExtraService
                                                              ? Icons
                                                                  .cleaning_services_outlined
                                                              : Icons
                                                                  .handyman_outlined,
                                                          size: 12,
                                                          color: repair
                                                                  .isExtraService
                                                              ? Colors.purple
                                                                  .shade800
                                                              : Colors.blue
                                                                  .shade800,
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          repair.isExtraService
                                                              ? 'Extra'
                                                              : 'Repair',
                                                          style: TextStyle(
                                                            color: repair
                                                                    .isExtraService
                                                                ? Colors.purple
                                                                    .shade800
                                                                : Colors.blue
                                                                    .shade800,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 10,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: statusColor.withValues(
                                                      alpha: 0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: statusColor
                                                        .withValues(alpha: 0.3),
                                                  ),
                                                ),
                                                child: Text(
                                                  repair.status,
                                                  style: TextStyle(
                                                    color: statusColor,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),

                                          // Issue Title
                                          Text(
                                            repair.category,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          const SizedBox(height: 4),

                                          // Property & Room info
                                          Row(
                                            children: [
                                              Icon(Icons.home_work_outlined,
                                                  size: 14,
                                                  color: Colors.grey[600]),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  '${repair.propertyName ?? 'Property'}${repair.roomNumber != null ? ' • Unit ${repair.roomNumber}' : ''}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[700],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),

                                          // Staff Duty Badge (Read-only for Customer)
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: repair.staffName !=
                                                          null
                                                      ? Colors.blue.shade50
                                                      : Colors.amber.shade50,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      repair.staffName != null
                                                          ? Icons.person_rounded
                                                          : Icons
                                                              .pending_outlined,
                                                      size: 14,
                                                      color: repair.staffName !=
                                                              null
                                                          ? Colors.blue.shade800
                                                          : Colors
                                                              .amber.shade800,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      repair.staffName != null
                                                          ? 'Technician: ${repair.staffName}'
                                                          : 'Awaiting Staff Assignment',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: repair
                                                                    .staffName !=
                                                                null
                                                            ? Colors
                                                                .blue.shade900
                                                            : Colors
                                                                .amber.shade900,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (repair.status.toLowerCase() ==
                                                  'resolved')
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 5),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.shade50,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    border: Border.all(
                                                        color: Colors
                                                            .green.shade200),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.verified_rounded,
                                                        size: 13,
                                                        color:
                                                            Color(0xFF10B981),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        repair.completionImages
                                                                .isNotEmpty
                                                            ? 'Proof Attached'
                                                            : 'Resolved',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color:
                                                              Color(0xFF15803D),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (repair.description != null &&
                                              repair.description!
                                                  .trim()
                                                  .isNotEmpty) ...[
                                            const SizedBox(height: 12),
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                repair.description!.trim(),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.grey.shade700,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          const Divider(height: 1),
                                          const SizedBox(height: 8),

                                          // Bottom Row: Date & Priority
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                _formatDate(repair.createdAt),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[500],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: priorityColor
                                                      .withValues(alpha: 0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  '${repair.priority} Priority',
                                                  style: TextStyle(
                                                    color: priorityColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: _tabController.index == 1
            ? 'Request Extra Service'
            : 'Report a Repair',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateRepairRequestPage(
                tenantId: widget.tenantId,
                initialServiceType:
                    _tabController.index == 1 ? 'Extras' : 'Repairs',
              ),
            ),
          );
          _loadRepairs();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
