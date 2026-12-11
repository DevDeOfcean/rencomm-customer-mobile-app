import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/di/injection_container.dart';
import '../../core/models/lease_model.dart';
import '../../core/models/payment_model.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/tenant_repository.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/make_payment_modal.dart';

class PaymentHistoryPage extends StatefulWidget {
  final String? tenantId;

  const PaymentHistoryPage({super.key, this.tenantId});

  @override
  State<PaymentHistoryPage> createState() => _PaymentHistoryPageState();
}

class _PaymentHistoryPageState extends State<PaymentHistoryPage> {
  late final TenantRepository _tenantRepository;

  bool _isLoading = true;
  String? _errorMessage;

  String? _tenantId;

  List<PaymentModel> _payments = [];
  double _totalPaid = 0.0;
  double _totalAmount = 0.0;
  double _totalPending = 0.0;

  String? _activePropertyName;
  String? _activeRoomNumber;

  String _selectedFilter = 'all'; // 'all', 'rent', 'deposit'
  String? _downloadingReceiptId;

  @override
  void initState() {
    super.initState();
    _tenantRepository = TenantRepository(getIt<ApiClient>());

    _tenantId = widget.tenantId;
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      _tenantId ??= authState.user.id;
    }

    _loadData();
  }

  Future<void> _loadData() async {
    if (_tenantId == null || _tenantId!.isEmpty) {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        _tenantId = widget.tenantId ?? authState.user.id;
      }
    }

    if (_tenantId == null || _tenantId!.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'User session not found. Please log in again.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Fetch payments with current filter
      final paymentResult = await _tenantRepository.getTenantPayments(
        tenantId: _tenantId!,
        type: _selectedFilter == 'all' ? null : _selectedFilter,
        page: 1,
        limit: 50,
      );

      // 2. Fetch leases for property/room context
      List<LeaseModel> leases = [];
      try {
        leases = await _tenantRepository.getLeasesByTenantId(_tenantId!);
      } catch (_) {}

      String? propName;
      String? roomNum;
      if (leases.isNotEmpty) {
        final activeLease = leases.firstWhere(
          (l) => l.status.toLowerCase() == 'active',
          orElse: () => leases.first,
        );
        propName = activeLease.propertyName;
        roomNum = activeLease.roomNumber;
      }

      final List<PaymentModel> rawList =
          (paymentResult['payments'] as List<dynamic>?)?.cast<PaymentModel>() ??
              [];

      if (mounted) {
        setState(() {
          _payments = rawList;
          _totalPaid = paymentResult['totalPaid'] ?? 0.0;
          _totalAmount = paymentResult['totalAmount'] ?? 0.0;
          _totalPending = paymentResult['totalPending'] ?? 0.0;
          _activePropertyName = propName;
          _activeRoomNumber = roomNum;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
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
    if (_tenantId == null || _tenantId!.isEmpty) return;

    MakePaymentModal.show(
      context,
      tenantId: _tenantId!,
      pendingAmount: _totalPending > 0 ? _totalPending : null,
      propertyName: _activePropertyName,
      roomNumber: _activeRoomNumber,
      asDialog: true,
      onPaymentSuccess: () {
        _loadData();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Payment History',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: AppTheme.gray900,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryBlue),
            onPressed: _loadData,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _openMakePaymentModal,
              style: TextButton.styleFrom(
                backgroundColor: AppTheme.primaryBlueLighter,
                foregroundColor: AppTheme.primaryBlue,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                'Add Payment',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primaryBlue,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
                ),
              )
            : _errorMessage != null
                ? _buildErrorState()
                : CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // Financial Summary Header
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFinancialOverview(),
                              const SizedBox(height: 20),
                              _buildFilterChips(),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Transactions (${_payments.length})',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.gray900,
                                    ),
                                  ),
                                  if (_payments.isNotEmpty)
                                    Text(
                                      'Sorted by newest',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: AppTheme.gray500,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Transactions List or Empty State
                      _payments.isEmpty
                          ? SliverFillRemaining(
                              hasScrollBody: false,
                              child: _buildEmptyState(),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final payment = _payments[index];
                                    return _buildPaymentCard(payment);
                                  },
                                  childCount: _payments.length,
                                ),
                              ),
                            ),
                    ],
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openMakePaymentModal,
        backgroundColor: AppTheme.primaryBlue,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          'Add Payment',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildFinancialOverview() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppTheme.gray200),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildFinancialMetric(
                  title: 'Total Paid',
                  amount: _totalPaid,
                  color: AppTheme.successColor,
                  bgColor: AppTheme.successColor.withValues(alpha: 0.1),
                  icon: Icons.check_circle_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 48,
                color: AppTheme.gray200,
                margin: const EdgeInsets.symmetric(horizontal: 8),
              ),
              Expanded(
                child: _buildFinancialMetric(
                  title: 'Pending Due',
                  amount: _totalPending,
                  color: _totalPending > 0
                      ? AppTheme.warningColor
                      : AppTheme.gray500,
                  bgColor: _totalPending > 0
                      ? AppTheme.warningColor.withValues(alpha: 0.12)
                      : AppTheme.gray100,
                  icon: _totalPending > 0
                      ? Icons.timer_outlined
                      : Icons.done_all_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 48,
                color: AppTheme.gray200,
                margin: const EdgeInsets.symmetric(horizontal: 8),
              ),
              Expanded(
                child: _buildFinancialMetric(
                  title: 'Contract Total',
                  amount: _totalAmount,
                  color: AppTheme.primaryBlue,
                  bgColor: AppTheme.primaryBlueLighter,
                  icon: Icons.receipt_rounded,
                ),
              ),
            ],
          ),
          if (_totalPending > 0) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Outstanding Rental Balance',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.gray800,
                        ),
                      ),
                      Text(
                        'Pay now to keep your tenancy up-to-date',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppTheme.gray500,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: _openMakePaymentModal,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Add Payment',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFinancialMetric({
    required String title,
    required double amount,
    required Color color,
    required Color bgColor,
    required IconData icon,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.gray500,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'QR ${amount.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.gray900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(id: 'all', label: 'All Transactions'),
          const SizedBox(width: 8),
          _buildFilterChip(id: 'rent', label: 'Monthly Rent'),
          const SizedBox(width: 8),
          _buildFilterChip(id: 'deposit', label: 'Security Deposits'),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String id, required String label}) {
    final isSelected = _selectedFilter == id;
    return GestureDetector(
      onTap: () {
        if (_selectedFilter != id) {
          setState(() {
            _selectedFilter = id;
          });
          _loadData();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.gray300,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : AppTheme.gray700,
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentCard(PaymentModel payment) {
    final isDownloading = _downloadingReceiptId == payment.id;
    final dateStr = DateFormat('dd MMM yyyy').format(payment.paymentDate);

    // Method presentation
    IconData methodIcon = Icons.credit_card_rounded;
    String methodLabel = 'Card';
    final m = payment.paymentMethod.toLowerCase();
    if (m.contains('bank')) {
      methodIcon = Icons.account_balance_rounded;
      methodLabel = 'Bank Transfer';
    } else if (m.contains('cash')) {
      methodIcon = Icons.payments_rounded;
      methodLabel = 'Cash';
    } else if (m.contains('cheque')) {
      methodIcon = Icons.sticky_note_2_rounded;
      methodLabel = 'Cheque';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Status badge, type & amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      payment.isSecurityDeposit
                          ? Icons.shield_outlined
                          : Icons.check_circle_rounded,
                      color: payment.isSecurityDeposit
                          ? Colors.purple
                          : AppTheme.successColor,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payment.isSecurityDeposit
                              ? 'Security Deposit'
                              : 'Monthly Rent',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.gray900,
                          ),
                        ),
                        Text(
                          dateStr,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.gray500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'QR ${payment.amount.toStringAsFixed(2)}',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'PAID',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.successColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Middle: Property info & Receipt number
            Row(
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  size: 16,
                  color: AppTheme.gray400,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    payment.propertyName ??
                        _activePropertyName ??
                        'Rental Property',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.gray700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (payment.roomNumber != null &&
                    payment.roomNumber!.isNotEmpty) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.gray100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Unit ${payment.roomNumber}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.gray600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),

            // Method & Receipt tag
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(methodIcon, size: 15, color: AppTheme.gray500),
                    const SizedBox(width: 6),
                    Text(
                      methodLabel,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.gray600,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(
                        ClipboardData(text: payment.receiptNumber));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Copied receipt #${payment.receiptNumber} to clipboard'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        payment.receiptNumber,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: AppTheme.primaryBlue,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (payment.notes != null && payment.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Note: ${payment.notes}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppTheme.gray500,
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Action Button: Download Receipt PDF
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    isDownloading ? null : () => _downloadReceipt(payment),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBlue,
                  side: const BorderSide(color: AppTheme.primaryBlueLighter),
                  backgroundColor: AppTheme.primaryBlueLighter.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: isDownloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.primaryBlue),
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded, size: 16),
                label: Text(
                  isDownloading ? 'Opening Receipt...' : 'Download Receipt (PDF)',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              size: 64,
              color: AppTheme.primaryBlue,
            ),
            const SizedBox(height: 20),
            Text(
              'No Payments Found',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.gray900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedFilter == 'all'
                  ? 'No payment transactions have been recorded yet.'
                  : 'No payments found for the selected filter.',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.gray500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _openMakePaymentModal,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                'Add First Payment',
                style: GoogleFonts.inter(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load payment history',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.gray900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'An unexpected error occurred.',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.gray600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadData,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
