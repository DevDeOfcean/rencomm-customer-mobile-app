import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injection_container.dart';
import '../../core/models/property_model.dart' as pm;
import '../../core/network/api_client.dart';
import '../../data/repositories/property_repository.dart';
import '../../data/repositories/repair_repository.dart';
import '../../data/repositories/tenant_repository.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/primary_button.dart';
import '../widgets/repair_media_widgets.dart';

class CreateRepairRequestPage extends StatefulWidget {
  final String? initialServiceType;
  final String? tenantId;

  const CreateRepairRequestPage({
    super.key,
    this.initialServiceType,
    this.tenantId,
  });

  @override
  State<CreateRepairRequestPage> createState() =>
      _CreateRepairRequestPageState();
}

class _CreateRepairRequestPageState extends State<CreateRepairRequestPage> {
  final _formKey = GlobalKey<FormState>();

  late String _serviceType;
  final List<pm.PropertyModel> _properties = [];
  String? _selectedPropertyId;
  String? _selectedRoom = 'Living Room';
  late String _selectedDepartment;
  String _selectedPriority = 'Medium';

  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final List<File> _issueMedia = [];

  bool _isLoadingProperties = true;
  bool _isSubmitting = false;

  static const List<String> _repairDepartments = [
    'Plumbing',
    'Electrical',
    'HVAC / AC',
    'Carpentry & Doors',
    'Appliance',
    'Painting & Walls',
    'General Maintenance',
  ];

  static const List<String> _extraDepartments = [
    'House Cleaning',
    'Laundry Services',
    'Pest Control',
    'Waste Management',
    'Gas Refill / Utilities',
    'Car Wash',
    'Other Extra Services',
  ];

  List<String> get _currentDepartments =>
      _serviceType == 'Extras' ? _extraDepartments : _repairDepartments;

  final List<String> _rooms = [
    'Living Room',
    'Kitchen',
    'Master Bedroom',
    'Bedroom 2',
    'Bathroom',
    'Balcony',
    'Entire Unit',
    'Other',
  ];

  final List<String> _priorities = [
    'Low',
    'Medium',
    'High',
    'Emergency',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialServiceType?.toLowerCase().contains('extra') == true) {
      _serviceType = 'Extras';
      _selectedDepartment = 'House Cleaning';
      _categoryController.text = 'Deep Cleaning';
    } else {
      _serviceType = 'Repairs';
      _selectedDepartment = 'Plumbing';
      _categoryController.text = 'Leakage / Pipe Issue';
    }
    _loadProperties();
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _setServiceType(String type) {
    if (_serviceType == type) return;
    setState(() {
      _serviceType = type;
      if (type == 'Extras') {
        _selectedDepartment = _extraDepartments.first;
        _categoryController.text = 'Deep Cleaning';
      } else {
        _selectedDepartment = _repairDepartments.first;
        _categoryController.text = 'Leakage / Pipe Issue';
      }
    });
  }

  void _onDepartmentChanged(String newDept) {
    setState(() {
      _selectedDepartment = newDept;
      switch (newDept) {
        case 'Plumbing':
          _categoryController.text = 'Leakage / Pipe Issue';
          break;
        case 'Electrical':
          _categoryController.text = 'Wiring / Switch / Socket';
          break;
        case 'HVAC / AC':
          _categoryController.text = 'AC Cooling Issue';
          break;
        case 'Carpentry & Doors':
          _categoryController.text = 'Door / Lock / Window Repair';
          break;
        case 'Appliance':
          _categoryController.text = 'Appliance Breakdown';
          break;
        case 'Painting & Walls':
          _categoryController.text = 'Wall Touch-up / Dampness';
          break;
        case 'General Maintenance':
          _categoryController.text = 'General Maintenance';
          break;
        case 'House Cleaning':
          _categoryController.text = 'Deep Cleaning';
          break;
        case 'Laundry Services':
          _categoryController.text = 'Wash & Iron';
          break;
        case 'Pest Control':
          _categoryController.text = 'Fumigation & Pest Control';
          break;
        case 'Waste Management':
          _categoryController.text = 'Bulk Trash Removal';
          break;
        case 'Gas Refill / Utilities':
          _categoryController.text = 'Cooking Gas Cylinder';
          break;
        case 'Car Wash':
          _categoryController.text = 'Vehicle Cleaning';
          break;
        case 'Other Extra Services':
          _categoryController.text = 'Extra Service Request';
          break;
        default:
          break;
      }
    });
  }

  Future<void> _loadProperties() async {
    try {
      final authState = context.read<AuthBloc>().state;
      String? tenantId = widget.tenantId;
      if (authState is AuthAuthenticated) {
        tenantId ??= authState.user.id;
      }

      if (tenantId != null) {
        try {
          final tenantRepo = TenantRepository(getIt<ApiClient>());
          final leases = await tenantRepo.getLeasesByTenantId(tenantId);
          final leaseProps = <pm.PropertyModel>[];
          for (final l in leases) {
            if (l.propertyDetails != null &&
                !leaseProps.any((p) => p.id == l.propertyDetails!.id)) {
              leaseProps.add(l.propertyDetails!);
            }
          }
          if (leaseProps.isNotEmpty && mounted) {
            setState(() {
              _properties
                ..clear()
                ..addAll(leaseProps);
              _selectedPropertyId = _properties.first.id;
              _isLoadingProperties = false;
            });
            return;
          }
        } catch (_) {
          // Fall through to PropertyRepository
        }
      }

      final propRepo = PropertyRepository(getIt<ApiClient>());
      final res = await propRepo.getProperties(limit: 50);
      if (mounted) {
        setState(() {
          _properties
            ..clear()
            ..addAll(res.data);
          if (_properties.isNotEmpty) {
            _selectedPropertyId = _properties.first.id;
          }
          _isLoadingProperties = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingProperties = false;
        });
      }
    }
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPropertyId == null && _properties.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a property')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final repo = RepairRepository(getIt<ApiClient>());
      final areaPrefix = _selectedRoom != null && _selectedRoom!.isNotEmpty
          ? '[Area: $_selectedRoom]'
          : '';
      final rawDesc = _descriptionController.text.trim();
      final fullDesc = rawDesc.isNotEmpty
          ? (areaPrefix.isNotEmpty ? '$areaPrefix $rawDesc' : rawDesc)
          : areaPrefix;

      final created = await repo.createRepairRequest(
        department: _selectedDepartment,
        category: _categoryController.text.trim(),
        priority: _selectedPriority,
        propertyId: _selectedPropertyId,
        roomId:
            null, // Area label is safely placed in description to avoid foreign-key violations
        description: fullDesc,
        images: _issueMedia.isNotEmpty ? List<File>.from(_issueMedia) : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_serviceType == 'Extras' ? 'Extra service' : 'Repair'} request created! Ticket: ${created.ticket}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e')),
        );
      }
    }
  }

  Future<void> _pickIssueMedia() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.media,
        allowMultiple: true,
      );
      if (result == null || !mounted) return;

      final picked = result.files
          .where((file) => file.path != null)
          .map((file) => File(file.path!))
          .toList();
      final remaining = 5 - _issueMedia.length;
      setState(() => _issueMedia.addAll(picked.take(remaining)));
      if (picked.length > remaining) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('A maximum of 5 media files is allowed.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to select media: $error')),
        );
      }
    }
  }

  Widget _buildIssueMediaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Issue Photos or Videos (Optional)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 4),
        const Text(
          'Add up to 5 files so staff can assess the issue before starting work.',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 10),
        if (_issueMedia.isNotEmpty) ...[
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _issueMedia.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final media = _issueMedia[index];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 82,
                        height: 82,
                        child: RepairMediaThumbnail(
                          source: media.path,
                          isLocalFile: true,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 3,
                      right: 3,
                      child: InkWell(
                        onTap: () =>
                            setState(() => _issueMedia.removeAt(index)),
                        child: const CircleAvatar(
                          radius: 11,
                          backgroundColor: Colors.black54,
                          child:
                              Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: _issueMedia.length >= 5 ? null : _pickIssueMedia,
          icon: const Icon(Icons.perm_media_outlined),
          label: Text(_issueMedia.isEmpty
              ? 'Select Photos or Videos'
              : 'Add More Media'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_serviceType == 'Extras'
            ? 'Request Extra Service'
            : 'Report a Repair'),
        elevation: 0,
      ),
      body: _isLoadingProperties
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Service Type Segmented Toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _setServiceType('Repairs'),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _serviceType == 'Repairs'
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '🛠️ Repair Request',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: _serviceType == 'Repairs'
                                          ? Colors.white
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _setServiceType('Extras'),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _serviceType == 'Extras'
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '✨ Extra Service',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: _serviceType == 'Extras'
                                          ? Colors.white
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Property Selection
                    if (_properties.isNotEmpty) ...[
                      const Text(
                        'Property *',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedPropertyId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        items: _properties.map((p) {
                          return DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              p.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() => _selectedPropertyId = val);
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Room / Area Selection
                    const Text(
                      'Area / Room *',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRoom,
                      isExpanded: true,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      items: _rooms.map((r) {
                        return DropdownMenuItem(value: r, child: Text(r));
                      }).toList(),
                      onChanged: (val) {
                        setState(() => _selectedRoom = val);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Department & Priority Row
                    Row(
                      children: [
                        // Department
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _serviceType == 'Extras'
                                    ? 'Service Category *'
                                    : 'Department *',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                key: ValueKey('dept_dropdown_$_serviceType'),
                                initialValue: _selectedDepartment,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                items: _currentDepartments.map((d) {
                                  return DropdownMenuItem(
                                      value: d,
                                      child: Text(d,
                                          overflow: TextOverflow.ellipsis));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    _onDepartmentChanged(val);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Priority
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Priority',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedPriority,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                items: _priorities.map((p) {
                                  return DropdownMenuItem(
                                      value: p, child: Text(p));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedPriority = val);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Category / Issue summary
                    Text(
                      _serviceType == 'Extras'
                          ? 'Service Required *'
                          : 'Issue Title / Summary *',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _categoryController,
                      decoration: InputDecoration(
                        hintText: _serviceType == 'Extras'
                            ? 'e.g., Deep cleaning of living room & kitchen'
                            : 'e.g., Leaking pipe under sink',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return _serviceType == 'Extras'
                              ? 'Please enter service required'
                              : 'Please enter issue summary';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description / Detailed Notes
                    Text(
                      _serviceType == 'Extras'
                          ? 'Special Instructions / Notes'
                          : 'Detailed Notes / Description',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: _serviceType == 'Extras'
                            ? 'Specify preferred schedule, timing, or special instructions...'
                            : 'Describe what happened, when it started, and any symptoms...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildIssueMediaSection(),
                    const SizedBox(height: 32),

                    // Submit Button
                    PrimaryButton(
                      text: _isSubmitting
                          ? 'Submitting...'
                          : (_serviceType == 'Extras'
                              ? 'Submit Service Request'
                              : 'Submit Repair Request'),
                      isLoading: _isSubmitting,
                      onPressed: () {
                        if (!_isSubmitting) {
                          _submitRequest();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
