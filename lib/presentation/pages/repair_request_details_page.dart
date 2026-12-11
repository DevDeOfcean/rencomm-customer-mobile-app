import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/constants/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/network/api_client.dart';
import '../../data/models/repair_request_model.dart';
import '../../data/repositories/repair_repository.dart';
import '../widgets/repair_media_widgets.dart';

class RepairRequestDetailsPage extends StatefulWidget {
  final RepairRequestModel repair;

  const RepairRequestDetailsPage({super.key, required this.repair});

  @override
  State<RepairRequestDetailsPage> createState() =>
      _RepairRequestDetailsPageState();
}

class _RepairRequestDetailsPageState extends State<RepairRequestDetailsPage> {
  late RepairRequestModel _repair;
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    _repair = widget.repair;
  }

  String _formatImageUrl(String url) {
    if (url.startsWith('data:image') ||
        url.startsWith('http://') ||
        url.startsWith('https://')) {
      return url;
    }
    final cleanBase = ApiConstants.baseUrl.replaceAll('/api', '');
    return '$cleanBase${url.startsWith('/') ? '' : '/'}$url';
  }

  Widget _buildImage(String url,
      {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (url.startsWith('data:image')) {
      try {
        final base64Data = url.split(',').last;
        final bytes = base64Decode(base64Data);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => Container(
            width: width,
            height: height,
            color: Colors.grey[200],
            child: const Icon(Icons.broken_image, size: 24, color: Colors.grey),
          ),
        );
      } catch (_) {
        return Container(
          width: width,
          height: height,
          color: Colors.grey[200],
          child: const Icon(Icons.broken_image, size: 24, color: Colors.grey),
        );
      }
    }

    return CachedNetworkImage(
      imageUrl: _formatImageUrl(url),
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, __) => Container(
        width: width,
        height: height,
        color: Colors.grey[200],
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      errorWidget: (_, __, ___) => Container(
        width: width,
        height: height,
        color: Colors.grey[200],
        child: const Icon(Icons.broken_image, color: Colors.grey),
      ),
    );
  }

  Widget _buildMediaThumbnail(
    String url, {
    required double width,
    required double height,
  }) {
    if (isRepairVideoMedia(url)) {
      return SizedBox(
        width: width,
        height: height,
        child: RepairMediaThumbnail(source: _formatImageUrl(url)),
      );
    }
    return _buildImage(url, width: width, height: height);
  }

  void _openFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: Center(
            child: isRepairVideoMedia(imageUrl)
                ? RepairVideoPlayer(source: _formatImageUrl(imageUrl))
                : InteractiveViewer(
                    child: imageUrl.startsWith('data:image')
                        ? Image.memory(base64Decode(imageUrl.split(',').last))
                        : CachedNetworkImage(
                            imageUrl: _formatImageUrl(imageUrl),
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                            errorWidget: (context, url, error) => const Icon(
                              Icons.broken_image,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                  ),
          ),
        ),
      ),
    );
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
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return dateStr;
    }
  }

  Future<void> _cancelRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            'Cancel ${_repair.isExtraService ? 'Extra Service' : 'Repair'} Request'),
        content: const Text(
          'Are you sure you want to cancel this request? You cannot undo this action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, Keep'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel Request'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isCancelling = true);
      try {
        final repo = RepairRepository(getIt<ApiClient>());
        await repo.cancelRepairRequest(_repair.id);
        if (mounted) {
          setState(() {
            _repair = RepairRequestModel(
              id: _repair.id,
              ticket: _repair.ticket,
              department: _repair.department,
              category: _repair.category,
              priority: _repair.priority,
              status: 'Cancelled',
              description: _repair.description,
              propertyId: _repair.propertyId,
              propertyName: _repair.propertyName,
              propertyAddress: _repair.propertyAddress,
              roomId: _repair.roomId,
              roomNumber: _repair.roomNumber,
              tenantId: _repair.tenantId,
              customerName: _repair.customerName,
              staffId: _repair.staffId,
              staffName: _repair.staffName,
              staffPhone: _repair.staffPhone,
              images: _repair.images,
              createdAt: _repair.createdAt,
              updatedAt: DateTime.now().toIso8601String(),
            );
            _isCancelling = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '${_repair.isExtraService ? 'Service' : 'Repair'} request cancelled'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isCancelling = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to cancel request: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(_repair.status);
    final priorityColor = _getPriorityColor(_repair.priority);

    return Scaffold(
      appBar: AppBar(
        title: Text('Ticket ${_repair.ticket}'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Type Pill, Status, and Priority Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _repair.isExtraService
                            ? Colors.purple.shade50
                            : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _repair.isExtraService
                              ? Colors.purple.shade200
                              : Colors.blue.shade200,
                        ),
                      ),
                      child: Text(
                        _repair.isExtraService
                            ? '✨ Extra Service'
                            : '🛠️ Repair',
                        style: TextStyle(
                          color: _repair.isExtraService
                              ? Colors.purple.shade800
                              : Colors.blue.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _repair.status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_repair.priority} Priority',
                    style: TextStyle(
                      color: priorityColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Issue Title & Department
            Text(
              _repair.category,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  _getDepartmentIcon(_repair.department, _repair.category),
                  size: 16,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 6),
                Text(
                  '${_repair.department} ${_repair.isExtraService ? 'Service' : 'Department'}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Reported: ${_formatDate(_repair.createdAt)}',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),

            // Assigned Staff Card (Authority: Property Admin)
            Text(
              'Technician & Duty Assignment',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _repair.staffName != null
                    ? Colors.blue.shade50
                    : Colors.amber.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _repair.staffName != null
                      ? Colors.blue.shade200
                      : Colors.amber.shade200,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _repair.staffName != null
                        ? Colors.blue.shade100
                        : Colors.amber.shade100,
                    radius: 22,
                    child: Icon(
                      _repair.staffName != null
                          ? Icons.person_rounded
                          : Icons.hourglass_top_rounded,
                      color: _repair.staffName != null
                          ? Colors.blue.shade800
                          : Colors.amber.shade800,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _repair.staffName != null
                              ? 'Assigned: ${_repair.staffName}'
                              : 'Staff Assignment Pending',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _repair.staffName != null
                                ? Colors.blue.shade900
                                : Colors.amber.shade900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _repair.staffName != null
                              ? 'Assigned by Property Admin for maintenance'
                              : 'Property manager is reviewing and will assign staff',
                          style: TextStyle(
                            fontSize: 12,
                            color: _repair.staffName != null
                                ? Colors.blue.shade700
                                : Colors.amber.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_repair.staffPhone != null &&
                      _repair.staffPhone!.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.phone, color: Colors.blue),
                      onPressed: () async {
                        final uri = Uri.parse('tel:${_repair.staffPhone}');
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        }
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Property and Room Location
            Text(
              'Location Details',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
            ),
            const SizedBox(height: 10),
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
                      const Icon(Icons.apartment_rounded,
                          size: 20, color: Colors.grey),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _repair.propertyName ?? 'Property',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  if (_repair.roomNumber != null &&
                      _repair.roomNumber!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.meeting_room_outlined,
                            size: 20, color: Colors.grey),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Unit / Room: ${_repair.roomNumber}',
                            style: TextStyle(
                                color: Colors.grey[700], fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_repair.propertyAddress != null &&
                      _repair.propertyAddress!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 20, color: Colors.grey),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _repair.propertyAddress!,
                            style: TextStyle(
                                color: Colors.grey[600], fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Description & Details
            Text(
              'Description & Details',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _repair.description != null &&
                            _repair.description!.trim().isNotEmpty
                        ? _repair.description!
                        : 'No additional notes provided.',
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                  if (_repair.images.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'My Reported Media (${_repair.images.length}):',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 85,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _repair.images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final imgUrl = _repair.images[idx];
                          return GestureDetector(
                            onTap: () => _openFullScreenImage(context, imgUrl),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _buildMediaThumbnail(
                                imgUrl,
                                width: 85,
                                height: 85,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Proof of Resolution Section (When Resolved or proof images present)
            if (_repair.status.toLowerCase() == 'resolved' ||
                _repair.completionImages.isNotEmpty ||
                (_repair.completionNotes != null &&
                    _repair.completionNotes!.isNotEmpty)) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF10B981),
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Repair Completed & Verified',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              if (_repair.resolvedAt != null)
                                Text(
                                  'Solved: ${_formatDate(_repair.resolvedAt!)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_repair.staffName != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Technician: ${_repair.staffName}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF14532D),
                        ),
                      ),
                    ],
                    if (_repair.completionNotes != null &&
                        _repair.completionNotes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Technician Resolution Notes:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Color(0xFF166534),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _repair.completionNotes!,
                        style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF14532D),
                            height: 1.4),
                      ),
                    ],
                    if (_repair.completionImages.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Proof of Resolution Media (${_repair.completionImages.length}):',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Color(0xFF166534),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap media to view the completed repair work.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF15803D)),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 95,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _repair.completionImages.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, idx) {
                            final imgUrl = _repair.completionImages[idx];
                            return GestureDetector(
                              onTap: () =>
                                  _openFullScreenImage(context, imgUrl),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: const Color(0xFF4ADE80),
                                      width: 1.5),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: _buildMediaThumbnail(
                                    imgUrl,
                                    width: 95,
                                    height: 95,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            const SizedBox(height: 12),

            // Cancel Button (Only if Pending)
            if (_repair.status.toLowerCase() == 'pending' ||
                _repair.status.toLowerCase() == 'timed out') ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isCancelling
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.red,
                          ),
                        )
                      : const Icon(Icons.cancel_outlined),
                  label: const Text('Cancel Repair Request'),
                  onPressed: _isCancelling ? null : _cancelRequest,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
