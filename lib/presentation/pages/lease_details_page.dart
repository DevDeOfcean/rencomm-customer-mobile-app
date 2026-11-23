import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/di/injection_container.dart';
import '../../core/models/lease_model.dart';
import '../../core/models/payment_model.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/tenant_repository.dart';
import '../widgets/make_payment_modal.dart';
import '../widgets/primary_button.dart';
import 'payment_history_page.dart';

class LeaseDetailsPage extends StatefulWidget {
  final LeaseModel? lease;

  const LeaseDetailsPage({super.key, this.lease});

  @override
  State<LeaseDetailsPage> createState() => _LeaseDetailsPageState();
}

class _LeaseDetailsPageState extends State<LeaseDetailsPage> {
  late final TenantRepository _tenantRepository;
  bool _isLoadingPayments = false;
  List<PaymentModel> _leasePayments = [];
  double _totalPaid = 0.0;
  double _totalPending = 0.0;
  String? _downloadingReceiptId;

  @override
  void initState() {
    super.initState();
    _tenantRepository = TenantRepository(getIt<ApiClient>());
    _totalPaid = widget.lease?.totalPaid ?? 0.0;
    _totalPending = widget.lease?.totalPending ?? 0.0;
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    final tenantId = widget.lease?.tenantId;
    if (tenantId == null || tenantId.isEmpty) return;

    setState(() {
      _isLoadingPayments = true;
    });

    try {
      final res = await _tenantRepository.getTenantPayments(
        tenantId: tenantId,
        leaseId: widget.lease?.id,
        limit: 10,
      );
      if (mounted) {
        setState(() {
          _leasePayments = (res['payments'] as List<dynamic>?)?.cast<PaymentModel>() ?? [];
          _totalPaid = res['totalPaid'] ?? _totalPaid;
          _totalPending = res['totalPending'] ?? _totalPending;
          _isLoadingPayments = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingPayments = false;
        });
      }
    }
  }

  Future<void> _downloadReceipt(PaymentModel payment) async {
    setState(() {
      _downloadingReceiptId = payment.id;
    });

    try {
      final url = await _tenantRepository.getReceiptUrl(payment.id);
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {
          await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open PDF viewer on this device.'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error downloading receipt: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloadingReceiptId = null;
        });
      }
    }
  }

  void _openMakePaymentModal() {
    final lease = widget.lease;
    if (lease == null) return;

    MakePaymentModal.show(
      context,
      tenantId: lease.tenantId,
      leaseId: lease.id,
      pendingAmount: _totalPending > 0 ? _totalPending : lease.rentAmount,
      propertyName: lease.propertyName,
      roomNumber: lease.roomNumber,
      asDialog: true,
      onPaymentSuccess: () {
        _loadPayments();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lease = widget.lease;
    final dateFormat = DateFormat('dd MMM yyyy');
    final startDateStr = lease != null ? dateFormat.format(lease.startDate) : '01 Jan 2024';
    final endDateStr = lease != null
        ? (lease.endDate != null ? dateFormat.format(lease.endDate!) : 'Ongoing')
        : '31 Dec 2024';
    final isActive = lease?.status.toLowerCase() == 'active';
    final latestPayment = _leasePayments.isNotEmpty ? _leasePayments.first : null;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Lease Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loadPayments,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Hero Property & Room Card
            _buildPropertyHeroCard(lease, isActive),

            const SizedBox(height: 20),

            // 2. Lease Terms & Rates Grid
            _buildLeaseTermsGrid(lease, startDateStr, endDateStr),

            const SizedBox(height: 20),

            // 3. Payment Summary Card
            _buildPaymentSummaryCard(latestPayment),

            const SizedBox(height: 20),

            // 4. Recent Payments List
            _buildRecentPaymentsSection(),

            const SizedBox(height: 20),

            // 5. Amenities & Services Included
            _buildAmenitiesSection(),

            const SizedBox(height: 28),

            PrimaryButton(
              text: 'Make / Record Payment',
              onPressed: _openMakePaymentModal,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyHeroCard(LeaseModel? lease, bool isActive) {
    final propertyName = lease?.propertyName ?? 'Property';
    final roomNumber = lease?.roomNumber ?? 'N/A';
    final address = lease?.propertyDetails?.address;

    // Resolve Property Type
    final rawPropType =
        (lease?.propertyDetails?.type ?? '').trim().toUpperCase();
    final String formattedPropType;
    if (rawPropType == 'VILLA') {
      formattedPropType = 'Villa';
    } else if (rawPropType == 'FLAT') {
      formattedPropType = 'Flat / Apartment';
    } else if (rawPropType.isNotEmpty) {
      formattedPropType = lease!.propertyDetails!.type;
    } else {
      formattedPropType = 'Residential Property';
    }

    // Resolve Room Type and Floor Name
    final roomType = (lease?.roomDetails?.type ?? '').trim();
    final rawFloor = (lease?.roomDetails?.floorName ?? '').trim();
    final floorLabel = rawFloor.isNotEmpty
        ? (rawFloor.toLowerCase().contains('floor')
            ? rawFloor
            : 'Floor $rawFloor')
        : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Building icon + Property Name & Status
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  rawPropType == 'VILLA'
                      ? Icons.villa_rounded
                      : Icons.apartment_rounded,
                  color: AppTheme.primaryBlue,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROPERTY',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppTheme.gray500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      propertyName,
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (address != null && address.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 13, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.gray600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFECFDF5)
                      : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isActive
                        ? const Color(0xFFA7F3D0)
                        : Colors.grey.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.successColor
                            : Colors.grey[600],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isActive ? 'Active' : (lease?.status ?? 'Inactive'),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isActive
                            ? const Color(0xFF047857)
                            : Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Room / Space and Property Type Badges
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.gray200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.meeting_room_rounded,
                          size: 18,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              roomType.isNotEmpty ? roomType : 'Room / Space',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: AppTheme.gray500,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Room $roomNumber',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.gray900,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.gray200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          rawPropType == 'VILLA'
                              ? Icons.villa_outlined
                              : Icons.apartment_rounded,
                          size: 18,
                          color: const Color(0xFF059669),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              floorLabel ?? 'Property Type',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: AppTheme.gray500,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              formattedPropType,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.gray900,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeaseTermsGrid(
      LeaseModel? lease, String startDateStr, String endDateStr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Lease Terms & Rates',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.gray900,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.gray200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.payments_rounded,
                            size: 18, color: AppTheme.primaryBlue),
                        const SizedBox(width: 6),
                        Text(
                          'Rent Amount',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.gray600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'QR ${lease?.rentAmount.toStringAsFixed(2) ?? "0.00"}',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'per month',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.gray500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.gray200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shield_outlined,
                            size: 18, color: Color(0xFF0EA5E9)),
                        SizedBox(width: 6),
                        Text(
                          'Security Deposit',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.gray600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'QR ${lease?.securityDeposit.toStringAsFixed(2) ?? "0.00"}',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Refundable',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.gray500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Duration Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gray200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  size: 20,
                  color: Color(0xFF7C3AED),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contract Duration',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.gray500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$startDateStr  –  $endDateStr',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lease?.isRecurring == true
                          ? 'Ongoing month-to-month tenancy'
                          : 'Fixed term lease',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentSummaryCard(PaymentModel? latestPayment) {
    final bool hasPending = _totalPending > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Payment Summary',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.gray900,
                ),
              ),
              TextButton.icon(
                onPressed: _openMakePaymentModal,
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlueLighter,
                  foregroundColor: AppTheme.primaryBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Payment',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 15, color: AppTheme.successColor),
                          SizedBox(width: 4),
                          Text(
                            'Paid Amount',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'QR ${_totalPaid.toStringAsFixed(2)}',
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.successColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: hasPending
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: hasPending
                          ? const Color(0xFFFECACA)
                          : AppTheme.gray200,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            hasPending
                                ? Icons.pending_outlined
                                : Icons.verified_rounded,
                            size: 15,
                            color: hasPending
                                ? AppTheme.errorColor
                                : AppTheme.gray500,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            hasPending ? 'Pending Amount' : 'Balance Status',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: hasPending
                                  ? const Color(0xFF991B1B)
                                  : AppTheme.gray600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasPending
                            ? 'QR ${_totalPending.toStringAsFixed(2)}'
                            : 'All Settled',
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: hasPending
                              ? AppTheme.errorColor
                              : AppTheme.gray800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (latestPayment != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _downloadingReceiptId == latestPayment.id
                  ? null
                  : () => _downloadReceipt(latestPayment),
              icon: _downloadingReceiptId == latestPayment.id
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.receipt_long_rounded, size: 18),
              label: Text(
                'Download Latest Receipt (${latestPayment.receiptNumber})',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryBlue,
                side: const BorderSide(color: AppTheme.primaryBlue),
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentPaymentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Payments',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.gray900,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PaymentHistoryPage(),
                  ),
                );
              },
              child: Text(
                'View All',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_isLoadingPayments)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else if (_leasePayments.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.gray100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_outlined, color: AppTheme.gray500),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No payment records found for this lease.',
                    style:
                        GoogleFonts.inter(color: AppTheme.gray600, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: _openMakePaymentModal,
                  child: const Text('Pay Now'),
                ),
              ],
            ),
          )
        else
          ..._leasePayments.map((payment) {
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppTheme.gray200),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppTheme.successColor,
                    size: 18,
                  ),
                ),
                title: Text(
                  '${payment.isSecurityDeposit ? "Security Deposit" : "Rent"} - QR ${payment.amount.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(
                  '${payment.receiptNumber} • ${DateFormat("dd MMM yyyy").format(payment.paymentDate)}',
                  style:
                      GoogleFonts.inter(fontSize: 12, color: AppTheme.gray600),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.picture_as_pdf_outlined,
                      color: AppTheme.primaryBlue),
                  tooltip: 'Download Receipt',
                  onPressed: () => _downloadReceipt(payment),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildAmenitiesSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined,
                  size: 20, color: AppTheme.primaryBlue),
              SizedBox(width: 8),
              Text(
                'Included Utilities & Services',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.gray900,
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _AmenityChip(
                icon: Icons.handyman_outlined,
                label: 'Maintenance Included',
              ),
              _AmenityChip(
                icon: Icons.local_parking_outlined,
                label: 'Reserved Parking',
              ),
              _AmenityChip(
                icon: Icons.bolt_outlined,
                label: 'Water & Electricity Tracking',
              ),
              _AmenityChip(
                icon: Icons.ac_unit_outlined,
                label: 'AC Maintenance',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AmenityChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _AmenityChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.gray200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryBlue),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.gray800,
            ),
          ),
        ],
      ),
    );
  }
}
