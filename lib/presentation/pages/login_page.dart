import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/primary_button.dart';
import 'main_page.dart';
import 'otp_verification_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _phoneController = TextEditingController();
  String _countryCode = '+974';
  String _countryFlag = '🇶🇦';

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _onPhoneLoginPressed() {
    final rawPhone = _phoneController.text.trim();
    if (rawPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your phone number')),
      );
      return;
    }

    final fullPhone = '$_countryCode $rawPhone';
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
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
                      'Sign in or create an account with your phone number',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _buildPhoneLoginForm(theme, isLoading),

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

  Widget _buildPhoneLoginForm(ThemeData theme, bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Phone Number',
            hintText: 'e.g. 50 123 4567',
            prefixIcon: PopupMenuButton<Map<String, String>>(
              initialValue: {'code': _countryCode, 'flag': _countryFlag},
              onSelected: (val) {
                setState(() {
                  _countryCode = val['code']!;
                  _countryFlag = val['flag']!;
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
                    Text(_countryFlag, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 4),
                    Text(
                      _countryCode,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const Icon(Icons.keyboard_arrow_down,
                        size: 16, color: Colors.grey),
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
          'Tenants will sign in to their existing account. New customers can create an account with this number.',
          style:
              theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          text: isLoading ? 'Sending OTP...' : 'Continue with OTP',
          onPressed: isLoading ? () {} : _onPhoneLoginPressed,
        ),
      ],
    );
  }
}
