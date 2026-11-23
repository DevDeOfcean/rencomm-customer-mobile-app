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

class MakePaymentModal extends StatefulWidget {
  final String tenantId;
  final double? pendingAmount;
  final String? leaseId;
  final String? propertyName;
  final String? roomNumber;
  final VoidCallback? onPaymentSuccess;
  final bool isDialog;

  const MakePaymentModal({
    super.key,
    required this.tenantId,
    this.pendingAmount,
    this.leaseId,
    this.propertyName,
    this.roomNumber,
    this.onPaymentSuccess,
    this.isDialog = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String tenantId,
    double? pendingAmount,
    String? leaseId,
    String? propertyName,
    String? roomNumber,
    VoidCallback? onPaymentSuccess,
    bool asDialog = false,
  }) {
    if (asDialog) {
      return showDialog<bool>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: MakePaymentModal(
              tenantId: tenantId,
              pendingAmount: pendingAmount,
              leaseId: leaseId,
              propertyName: propertyName,
              roomNumber: roomNumber,
              onPaymentSuccess: onPaymentSuccess,
              isDialog: true,
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MakePaymentModal(
        tenantId: tenantId,
        pendingAmount: pendingAmount,
        leaseId: leaseId,
        propertyName: propertyName,
        roomNumber: roomNumber,
        onPaymentSuccess: onPaymentSuccess,
      ),
    );
  }

  @override
  State<MakePaymentModal> createState() => _MakePaymentModalState();
}

class _MakePaymentModalState extends State<MakePaymentModal> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final _transactionIdController = TextEditingController();

  late final TenantRepository _tenantRepository;

  bool _isLoading = false;
  List<LeaseModel> _leases = [];
  String? _selectedLeaseId;
  String _paymentMethod = 'Cash'; // 'Cash', 'Bank Transfer'
  bool _isSecurityDeposit = false;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tenantRepository = TenantRepository(getIt<ApiClient>());

    // Pre-fill pending amount if available
    if (widget.pendingAmount != null && widget.pendingAmount! > 0) {
      _amountController.text = widget.pendingAmount!.toStringAsFixed(2);
    }

    _selectedLeaseId = widget.leaseId;
    _loadLeases();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _transactionIdController.dispose();
    super.dispose();
  }

  Future<void> _loadLeases() async {
    try {
      final leases = await _tenantRepository.getLeasesByTenantId(widget.tenantId);
      if (mounted) {
        setState(() {
          _leases = leases;
          if (_selectedLeaseId == null && leases.isNotEmpty) {
            final activeLease = leases.firstWhere(
              (l) => l.status.toLowerCase() == 'active',
              orElse: () => leases.first,
            );
            _selectedLeaseId = activeLease.id;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: AppTheme.lightTheme.copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryBlue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) return;

    final double amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid payment amount greater than zero.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (!_isSecurityDeposit &&
        widget.pendingAmount != null &&
        widget.pendingAmount! > 0 &&
        amount > widget.pendingAmount!) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Overpayment Warning',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'The entered amount (QR ${amount.toStringAsFixed(2)}) is more than the pending amount (QR ${widget.pendingAmount!.toStringAsFixed(2)}). Do you want to proceed?',
            style: GoogleFonts.inter(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Proceed'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final payment = await _tenantRepository.addTenantPayment(
        tenantId: widget.tenantId,
        amount: amount,
        paymentDate: _selectedDate,
        leaseId: _selectedLeaseId,
        paymentMethod: _paymentMethod.toLowerCase(),
        transactionId: _paymentMethod.toLowerCase() == 'bank transfer' &&
                _transactionIdController.text.trim().isNotEmpty
            ? _transactionIdController.text.trim()
            : null,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : 'Payment recorded via Customer App',
        isSecurityDeposit: _isSecurityDeposit,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        widget.onPaymentSuccess?.call();
        Navigator.of(context).pop(true);

        _showSuccessDialog(payment);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showSuccessDialog(PaymentModel payment) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.successColor,
                size: 64,
              ),
              const SizedBox(height: 20),
              Text(
                'Payment Recorded!',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.gray900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Payment of QR ${payment.amount.toStringAsFixed(2)} has been recorded as PAID.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppTheme.gray600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.gray100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.gray200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Receipt Number',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.gray600,
                      ),
                    ),
                    Text(
                      payment.receiptNumber,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryBlue,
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
                      onPressed: () async {
                        try {
                          final url =
                              await _tenantRepository.getReceiptUrl(payment.id);
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            try {
                              await launchUrl(uri,
                                  mode: LaunchMode.externalApplication);
                            } catch (_) {
                              await launchUrl(uri,
                                  mode: LaunchMode.inAppBrowserView);
                            }
                          }
                        } catch (_) {
                          if (dialogCtx.mounted) {
                            ScaffoldMessenger.of(dialogCtx).showSnackBar(
                              const SnackBar(
                                content: Text('Could not open receipt PDF'),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: Text(
                        'Download PDF',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Done',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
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
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: widget.isDialog
            ? BorderRadius.circular(24)
            : const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, widget.isDialog ? 24 : 16, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!widget.isDialog) ...[
                // Drag Handle
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.gray300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Title and Close (responsive & overflow-safe)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlueLighter,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppTheme.primaryBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Record Payment',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.gray900,
                          ),
                        ),
                        Text(
                          'Enter payment details & mark as paid',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.gray500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppTheme.gray500),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Property / Lease info banner
              if (widget.propertyName != null || _leases.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primaryBlue.withValues(alpha: 0.08),
                        AppTheme.primaryBlueDark.withValues(alpha: 0.04),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.apartment_rounded,
                        color: AppTheme.primaryBlue,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.propertyName ??
                                  (_leases.isNotEmpty
                                      ? (_leases.first.roomNumber != null
                                          ? 'Unit ${_leases.first.roomNumber}'
                                          : 'Active Tenancy')
                                      : 'Active Tenancy'),
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.gray900,
                              ),
                            ),
                            if (widget.roomNumber != null &&
                                widget.roomNumber!.isNotEmpty)
                              Text(
                                'Room: ${widget.roomNumber}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppTheme.gray600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.pendingAmount != null &&
                          widget.pendingAmount! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.warningColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Due: QR ${widget.pendingAmount!.toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),

              // Amount Input
              Text(
                'Payment Amount (QR)',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.gray700,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.gray900,
                ),
                decoration: InputDecoration(
                  prefixIcon: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'QR',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                  ),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 0, minHeight: 0),
                  hintText: '0.00',
                  filled: true,
                  fillColor: AppTheme.gray50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gray200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gray200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppTheme.primaryBlue, width: 2),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an amount';
                  }
                  final numVal = double.tryParse(value.trim());
                  if (numVal == null || numVal <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),

              // Quick balance chips if pending exists
              if (widget.pendingAmount != null && widget.pendingAmount! > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: Text(
                        'Full Pending Balance (QR ${widget.pendingAmount!.toStringAsFixed(0)})',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      backgroundColor: AppTheme.primaryBlueLighter,
                      side: BorderSide.none,
                      onPressed: () {
                        setState(() {
                          _amountController.text =
                              widget.pendingAmount!.toStringAsFixed(2);
                        });
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),

              // Payment Method (Matching Property Admin app)
              Text(
                'Payment Method',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.gray700,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.payment_rounded,
                      color: AppTheme.primaryBlue),
                  filled: true,
                  fillColor: AppTheme.gray50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gray200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gray200),
                  ),
                ),
                items: ['Cash', 'Bank Transfer']
                    .map((method) => DropdownMenuItem(
                          value: method,
                          child: Text(
                            method,
                            style: GoogleFonts.inter(fontSize: 14),
                          ),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _paymentMethod = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Transaction ID if Bank Transfer (Matching Property Admin app)
              if (_paymentMethod.toLowerCase() == 'bank transfer') ...[
                Text(
                  'Transaction ID',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.gray700,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _transactionIdController,
                  decoration: InputDecoration(
                    hintText: 'Enter bank transaction reference number',
                    filled: true,
                    fillColor: AppTheme.gray50,
                    prefixIcon: const Icon(Icons.tag_rounded,
                        size: 20, color: AppTheme.primaryBlue),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.gray200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.gray200),
                    ),
                  ),
                  style: GoogleFonts.inter(fontSize: 14),
                  validator: (value) {
                    if (_paymentMethod.toLowerCase() == 'bank transfer' &&
                        (value == null || value.trim().isEmpty)) {
                      return 'Please enter transaction ID';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Payment Category Selector (Rent vs Security Deposit - responsive & overflow-safe)
              Text(
                'Payment Category',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.gray700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // Rent Payment (Default)
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _isSecurityDeposit = false;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 6),
                        decoration: BoxDecoration(
                          color: !_isSecurityDeposit
                              ? AppTheme.primaryBlue
                              : AppTheme.gray50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: !_isSecurityDeposit
                                ? AppTheme.primaryBlue
                                : AppTheme.gray300,
                            width: !_isSecurityDeposit ? 1.5 : 1,
                          ),
                          boxShadow: !_isSecurityDeposit
                              ? [
                                  BoxShadow(
                                    color: AppTheme.primaryBlue
                                        .withValues(alpha: 0.18),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.home_outlined,
                              size: 16,
                              color: !_isSecurityDeposit
                                  ? Colors.white
                                  : AppTheme.gray700,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Rent Payment',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: !_isSecurityDeposit
                                      ? Colors.white
                                      : AppTheme.gray700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Security Deposit
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _isSecurityDeposit = true;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 6),
                        decoration: BoxDecoration(
                          color: _isSecurityDeposit
                              ? const Color(0xFF7C3AED)
                              : AppTheme.gray50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isSecurityDeposit
                                ? const Color(0xFF7C3AED)
                                : AppTheme.gray300,
                            width: _isSecurityDeposit ? 1.5 : 1,
                          ),
                          boxShadow: _isSecurityDeposit
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF7C3AED)
                                        .withValues(alpha: 0.22),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 16,
                              color: _isSecurityDeposit
                                  ? Colors.white
                                  : AppTheme.gray700,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Security Deposit',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: _isSecurityDeposit
                                      ? Colors.white
                                      : AppTheme.gray700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 14, left: 2),
                child: Text(
                  _isSecurityDeposit
                      ? '• Security Deposit is a refundable guarantee (not deducted from monthly rent).'
                      : '• Monthly rent will automatically deduct from your outstanding rental balance.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _isSecurityDeposit
                        ? const Color(0xFF7C3AED)
                        : AppTheme.primaryBlue,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),

              // Payment Date Picker (Matching Property Admin app)
              InkWell(
                onTap: _selectDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Payment Date',
                    prefixIcon: const Icon(Icons.calendar_today_outlined,
                        color: AppTheme.primaryBlue),
                    filled: true,
                    fillColor: AppTheme.gray50,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.gray200),
                    ),
                  ),
                  child: Text(
                    DateFormat('MMM dd, yyyy').format(_selectedDate),
                    style: GoogleFonts.inter(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Notes (Matching Property Admin app)
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Notes (Optional)',
                  prefixIcon: const Icon(Icons.note_alt_outlined,
                      color: AppTheme.primaryBlue),
                  filled: true,
                  fillColor: AppTheme.gray50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.gray200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.gray200),
                  ),
                ),
                style: GoogleFonts.inter(fontSize: 14),
              ),
              const SizedBox(height: 24),

              // Save Payment Button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_outline_rounded,
                              size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Save Payment',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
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
}
