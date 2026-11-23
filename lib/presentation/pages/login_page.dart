import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/primary_button.dart';
import 'main_page.dart';
import 'otp_verification_page.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Tenant controllers
  final TextEditingController _tenantPhoneController = TextEditingController();
  String _tenantCountryCode = '+974';
  String _tenantCountryFlag = '🇶🇦';

  // Customer controllers
  final TextEditingController _customerIdentifierController = TextEditingController();
  final TextEditingController _customerPasswordController = TextEditingController();
  bool _obscureCustomerPassword = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tenantPhoneController.dispose();
    _customerIdentifierController.dispose();
    _customerPasswordController.dispose();
    super.dispose();
  }

  void _onCustomerLoginPressed() {
    final identifier = _customerIdentifierController.text.trim();
    final password = _customerPasswordController.text;

    if (identifier.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email or phone number')),
      );
      return;
    }
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your password')),
      );
      return;
    }

    context.read<AuthBloc>().add(
          AuthCustomerLoginRequested(
            identifier: identifier,
            password: password,
          ),
        );
  }

  void _onTenantLoginPressed() {
    final rawPhone = _tenantPhoneController.text.trim();
    if (rawPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your phone number')),
      );
      return;
    }

    final fullPhone = '$_tenantCountryCode $rawPhone';
    context.read<AuthBloc>().add(AuthRequestOtp(phone: fullPhone));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthOtpSent) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OtpVerificationPage(phone: state.phone),
                ),
              );
            } else if (state is AuthAuthenticated) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const MainPage(isGuest: false),
                ),
                (route) => false,
              );
            } else if (state is AuthCustomerRegistered) {
              _tabController.animateTo(0);
              if (state.email.isNotEmpty) {
                _customerIdentifierController.text = state.email;
              }
            } else if (state is AuthError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: theme.colorScheme.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (context, state) {
            final isLoading = state is AuthLoading;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.home_work_rounded,
                        size: 38,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      'Welcome to Rencomm',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      'Choose your login method to continue',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Segmented Tabs
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey.shade600,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      tabs: const [
                        Tab(text: 'Customer Login'),
                        Tab(text: 'Tenant Login (OTP)'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Tab Views
                  SizedBox(
                    height: 280,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // Tab 1: Customer Login
                        _buildCustomerLoginForm(theme, isLoading),

                        // Tab 2: Tenant OTP Login
                        _buildTenantLoginForm(theme, isLoading),
                      ],
                    ),
                  ),

                  // Guest Mode & Divider
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('OR', style: theme.textTheme.bodySmall),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    icon: Icon(
                      Icons.explore_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    label: Text(
                      'Continue as Guest',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    onPressed: () {
                      context.read<AuthBloc>().add(const AuthContinueAsGuest());
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MainPage(isGuest: true),
                        ),
                        (route) => false,
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text.rich(
                      TextSpan(
                        text: 'By continuing, you agree to our ',
                        style: theme.textTheme.bodySmall,
                        children: [
                          TextSpan(
                            text: 'Terms',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const TextSpan(text: ' and '),
                          TextSpan(
                            text: 'Privacy Policy',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCustomerLoginForm(ThemeData theme, bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _customerIdentifierController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Email or Phone Number',
            hintText: 'name@example.com or phone',
            prefixIcon: const Icon(Icons.person_outline_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: theme.cardColor,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _customerPasswordController,
          obscureText: _obscureCustomerPassword,
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: 'Enter your password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureCustomerPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
              ),
              onPressed: () {
                setState(() {
                  _obscureCustomerPassword = !_obscureCustomerPassword;
                });
              },
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: theme.cardColor,
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          text: isLoading ? 'Signing In...' : 'Sign In as Customer',
          onPressed: isLoading ? () {} : _onCustomerLoginPressed,
        ),
        const SizedBox(height: 14),
        Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Don't have an account? ",
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
              ),
              GestureDetector(
                onTap: () async {
                  final registeredEmail = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterPage()),
                  );
                  if (registeredEmail != null && registeredEmail.isNotEmpty) {
                    _customerIdentifierController.text = registeredEmail;
                    _tabController.animateTo(0);
                  }
                },
                child: Text(
                  'Register as Customer',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTenantLoginForm(ThemeData theme, bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _tenantPhoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Registered Phone Number',
            hintText: 'e.g. 50 123 4567',
            prefixIcon: PopupMenuButton<Map<String, String>>(
              initialValue: {'code': _tenantCountryCode, 'flag': _tenantCountryFlag},
              onSelected: (val) {
                setState(() {
                  _tenantCountryCode = val['code']!;
                  _tenantCountryFlag = val['flag']!;
                });
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: {'code': '+974', 'flag': '🇶🇦'},
                  child: Text('🇶🇦 Qatar (+974)'),
                ),
                const PopupMenuItem(
                  value: {'code': '+971', 'flag': '🇦🇪'},
                  child: Text('🇦🇪 UAE (+971)'),
                ),
                const PopupMenuItem(
                  value: {'code': '+966', 'flag': '🇸🇦'},
                  child: Text('🇸🇦 Saudi Arabia (+966)'),
                ),
                const PopupMenuItem(
                  value: {'code': '+968', 'flag': '🇴🇲'},
                  child: Text('🇴🇲 Oman (+968)'),
                ),
                const PopupMenuItem(
                  value: {'code': '+973', 'flag': '🇧🇭'},
                  child: Text('🇧🇭 Bahrain (+973)'),
                ),
                const PopupMenuItem(
                  value: {'code': '+965', 'flag': '🇰🇼'},
                  child: Text('🇰🇼 Kuwait (+965)'),
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_tenantCountryFlag, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 4),
                    Text(
                      _tenantCountryCode,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: theme.cardColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tenant accounts are provisioned by your Property Admin.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          text: isLoading ? 'Sending OTP...' : 'Send OTP & Login',
          onPressed: isLoading ? () {} : _onTenantLoginPressed,
        ),
      ],
    );
  }
}
