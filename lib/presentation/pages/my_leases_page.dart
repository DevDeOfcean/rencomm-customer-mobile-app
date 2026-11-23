import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'lease_details_page.dart';
import '../../core/di/injection_container.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../core/models/lease_model.dart';
import '../../core/network/api_client.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';

class MyLeasesPage extends StatefulWidget {
  const MyLeasesPage({super.key});

  @override
  State<MyLeasesPage> createState() => _MyLeasesPageState();
}

class _MyLeasesPageState extends State<MyLeasesPage> {
  bool isLoading = true;
  String? error;
  List<LeaseModel> leases = [];

  @override
  void initState() {
    super.initState();
    _loadLeases();
  }

  Future<void> _loadLeases() async {
    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        final userId = authState.user.id;
        final tenantRepo = TenantRepository(getIt<ApiClient>());
        final result = await tenantRepo.getLeasesByTenantId(userId);
        if (mounted) {
          setState(() {
            leases = result;
            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            error = 'Not authenticated';
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Leases'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!, style: const TextStyle(color: Colors.red)))
              : leases.isEmpty
                  ? const Center(child: Text('No leases found.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(24.0),
                      itemCount: leases.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final lease = leases[index];
                        final isActive = lease.status.toLowerCase() == 'active';
                        final dateFormat = DateFormat('dd MMM yyyy');
                        final dateRange = '${dateFormat.format(lease.startDate)} - ${lease.endDate != null ? dateFormat.format(lease.endDate!) : "Ongoing"}';
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Lease #${lease.id.length >= 4 ? lease.id.substring(0, 4) : lease.id}',
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isActive ? Colors.green.shade100 : Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        isActive ? 'Active' : 'Expired',
                                        style: TextStyle(
                                          color: isActive ? Colors.green.shade800 : Colors.grey.shade700,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  lease.propertyDetails?.name ?? 'Property Name',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_rounded, size: 16, color: Colors.grey),
                                    const SizedBox(width: 8),
                                    Text(dateRange, style: Theme.of(context).textTheme.bodyMedium),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'AED ${lease.rentAmount} / month',
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            color: Theme.of(context).colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                LeaseDetailsPage(lease: lease),
                                          ),
                                        );
                                      },
                                      child: const Text('View Details'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
