import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/di/injection_container.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/tenant_repository.dart';

typedef TenantIdLookup = Future<String?> Function();

class CustomerTenantFeatureGatePage extends StatefulWidget {
  final String title;
  final Widget Function(String tenantId) pageBuilder;
  final TenantIdLookup? tenantIdLookup;

  const CustomerTenantFeatureGatePage({
    super.key,
    required this.title,
    required this.pageBuilder,
    this.tenantIdLookup,
  });

  @override
  State<CustomerTenantFeatureGatePage> createState() =>
      _CustomerTenantFeatureGatePageState();
}

class _CustomerTenantFeatureGatePageState
    extends State<CustomerTenantFeatureGatePage> {
  Timer? _messageTimer;
  bool _isChecking = true;
  int _dotCount = 0;
  String? _tenantId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkTenantStatus();
  }

  void _startMessageAnimation() {
    _messageTimer?.cancel();
    _messageTimer = Timer.periodic(const Duration(milliseconds: 450), (_) {
      if (mounted && _isChecking) {
        setState(() => _dotCount = (_dotCount + 1) % 4);
      }
    });
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    super.dispose();
  }

  Future<String?> _lookupTenantId() {
    if (widget.tenantIdLookup != null) {
      return widget.tenantIdLookup!();
    }

    return TenantRepository(getIt<ApiClient>()).getLinkedTenantId();
  }

  Future<void> _checkTenantStatus() async {
    _startMessageAnimation();
    setState(() {
      _isChecking = true;
      _errorMessage = null;
      _tenantId = null;
    });

    try {
      final tenantId = await _lookupTenantId();
      if (!mounted) return;
      setState(() {
        _tenantId = tenantId;
        _isChecking = false;
      });
      _messageTimer?.cancel();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isChecking = false;
      });
      _messageTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tenantId = _tenantId;
    if (tenantId != null) {
      return widget.pageBuilder(tenantId);
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: _isChecking
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 42,
                      height: 42,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Checking if you are a tenant${'.' * _dotCount}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We are checking whether your phone number is linked to a tenant account.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                    ),
                  ],
                )
              : _errorMessage != null
                  ? _buildErrorState(context)
                  : _buildNoTenantState(context),
        ),
      ),
    );
  }

  Widget _buildNoTenantState(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.person_search_rounded,
          size: 56,
          color: Colors.grey.shade500,
        ),
        const SizedBox(height: 16),
        Text(
          'No tenant data yet',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'This feature is available to tenants. Once a property administrator registers a tenancy with your phone number, your ${widget.title.toLowerCase()} will appear here.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _checkTenantStatus,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Check again'),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline_rounded, size: 52, color: Colors.red.shade400),
        const SizedBox(height: 16),
        Text(
          'Could not check tenant status',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          _errorMessage!,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _checkTenantStatus,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Try again'),
        ),
      ],
    );
  }
}
