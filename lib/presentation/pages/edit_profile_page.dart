import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/di/injection_container.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/tenant_repository.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _qatarIdController;

  bool _isSaving = false;
  String? _tenantId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _qatarIdController = TextEditingController();

    _loadCurrentUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _qatarIdController.dispose();
    super.dispose();
  }

  void _loadCurrentUserData() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final user = authState.user;
      _tenantId = user.id;
      _nameController.text = user.name;
      _emailController.text = user.email;
      _phoneController.text = user.phone;
      _qatarIdController.text = user.qatarId ?? '';
    }
  }

  Future<void> _handleSave() async {
    if (_nameController.text.trim().isEmpty) {
      _showSnackbar('Please enter your full name', isError: true);
      return;
    }

    if (_phoneController.text.trim().isEmpty) {
      _showSnackbar('Please enter your phone number', isError: true);
      return;
    }

    if (_tenantId == null || _tenantId!.isEmpty) {
      _showSnackbar('Unable to identify account', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedName = _nameController.text.trim();
      final updatedEmail = _emailController.text.trim();
      final updatedPhone = _phoneController.text.trim();
      final updatedQatarId = _qatarIdController.text.trim();

      final authState = context.read<AuthBloc>().state;
      final isCustomer = authState is AuthAuthenticated && authState.user.role == 'customer';
      final previousQatarId = authState is AuthAuthenticated ? (authState.user.qatarId ?? '').trim() : '';
      final qatarIdChanged = updatedQatarId.isNotEmpty && updatedQatarId != previousQatarId;

      if (isCustomer) {
        final apiClient = getIt<ApiClient>();
        await apiClient.dio.put(
          '/auth/profile',
          data: {
            'name': updatedName,
            'email': updatedEmail.isNotEmpty ? updatedEmail : null,
            'phone': updatedPhone,
            'qatarId': updatedQatarId.isNotEmpty ? updatedQatarId : null,
          },
        );
      } else {
        final repository = TenantRepository(getIt<ApiClient>());
        await repository.updateTenant(_tenantId!, {
          'name': updatedName,
          'email': updatedEmail.isNotEmpty ? updatedEmail : null,
          'phone': updatedPhone,
          'qatarId': updatedQatarId.isNotEmpty ? updatedQatarId : null,
        });
      }

      // Refresh current user session state
      if (mounted) {
        context.read<AuthBloc>().add(const AuthGetCurrentUser());
        _showSnackbar(
          qatarIdChanged
              ? 'Profile updated. Qatar ID change submitted for Super Admin verification.'
              : 'Profile updated successfully!',
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        _showSnackbar('Failed to update profile: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            _tenantId = state.user.id;
            if (_nameController.text.isEmpty) {
              _nameController.text = state.user.name;
              _emailController.text = state.user.email;
              _phoneController.text = state.user.phone;
              _qatarIdController.text = state.user.qatarId ?? '';
            }
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Avatar display
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 52,
                        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                        child: Text(
                          _nameController.text.isNotEmpty
                              ? _nameController.text[0].toUpperCase()
                              : 'U',
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Name field
                CustomTextField(
                  label: 'Full Name',
                  hint: 'Enter your full name',
                  controller: _nameController,
                  prefixIcon: const Icon(Icons.person_outline, size: 20),
                ),
                const SizedBox(height: 18),

                // Email field
                CustomTextField(
                  label: 'Email Address',
                  hint: 'name@example.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                ),
                const SizedBox(height: 18),

                // Phone field
                CustomTextField(
                  label: 'Phone Number',
                  hint: '+974 5555 1234',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                ),
                const SizedBox(height: 18),

                // Qatar ID field
                CustomTextField(
                  label: 'Qatar ID (QID)',
                  hint: 'Enter Qatar ID Number',
                  controller: _qatarIdController,
                  keyboardType: TextInputType.number,
                  prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                ),
                const SizedBox(height: 8),

                Text(
                  'Note: Your phone number is also your sign-in identifier.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 40),

                // Save button
                PrimaryButton(
                  text: 'Save Changes',
                  isLoading: _isSaving,
                  onPressed: _handleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
