import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/user.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/auth/auth_event.dart';
import 'edit_profile_page.dart';
import 'my_documents_page.dart';

class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> {
  @override
  void initState() {
    super.initState();
    // Refresh user profile details when entering
    context.read<AuthBloc>().add(const AuthGetCurrentUser());
  }

  void _navigateToEditProfile() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const EditProfilePage()),
    );
    if (updated == true && mounted) {
      context.read<AuthBloc>().add(const AuthGetCurrentUser());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: AppTheme.gray900,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppTheme.gray900),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: _navigateToEditProfile,
            icon: const Icon(Icons.edit_rounded, size: 16, color: AppTheme.primaryBlue),
            label: Text(
              'Edit',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryBlue,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = (state is AuthAuthenticated) ? state.user : null;
          final isCustomer = user?.role == 'customer';
          final initial = (user != null && user.name.trim().isNotEmpty)
              ? user.name.trim()[0].toUpperCase()
              : 'U';

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header Card with Avatar
                _buildHeaderCard(context, user, initial, isCustomer),
                const SizedBox(height: 20),

                // 2. Personal Information Section
                _buildSectionTitle('Personal Information'),
                const SizedBox(height: 10),
                _buildPersonalInfoCard(context, user, isCustomer),
                const SizedBox(height: 24),

                // 3. Edit Profile Primary Action Button
                ElevatedButton.icon(
                  onPressed: _navigateToEditProfile,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(
                    'Edit Profile',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 4. Identity Documents / Additional Details
                if (isCustomer) ...[
                  _buildSectionTitle('Identity Documents'),
                  const SizedBox(height: 10),
                  _buildCustomerDocumentsCard(context, user),
                  const SizedBox(height: 24),
                ],

                // 5. Account Info Footer
                _buildAccountInfoFooter(context, user),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: AppTheme.gray700,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    User? user,
    String initial,
    bool isCustomer,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: isCustomer
                      ? const Color(0xFF0D9488).withValues(alpha: 0.12)
                      : AppTheme.primaryBlue.withValues(alpha: 0.12),
                  child: Text(
                    initial,
                    style: GoogleFonts.inter(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: isCustomer
                          ? const Color(0xFF0F766E)
                          : AppTheme.primaryBlue,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _navigateToEditProfile,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isCustomer ? const Color(0xFF0D9488) : AppTheme.primaryBlue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.edit,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            user?.name ?? 'Guest User',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.gray900,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            user?.email ?? 'No email provided',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppTheme.gray500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: isCustomer
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isCustomer
                    ? const Color(0xFFA7F3D0)
                    : const Color(0xFFBFDBFE),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isCustomer
                      ? Icons.verified_user_rounded
                      : Icons.shield_rounded,
                  size: 14,
                  color: isCustomer
                      ? const Color(0xFF047857)
                      : AppTheme.primaryBlue,
                ),
                const SizedBox(width: 6),
                Text(
                  isCustomer ? 'Customer Account' : 'Active Tenant',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isCustomer
                        ? const Color(0xFF047857)
                        : AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoCard(
    BuildContext context,
    User? user,
    bool isCustomer,
  ) {
    final phone = (user?.phone.isNotEmpty == true) ? user!.phone : 'Not provided';
    final qatarId = (user?.qatarId != null && user!.qatarId!.trim().isNotEmpty)
        ? user.qatarId!.trim()
        : 'Not provided';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildInfoRow(
            icon: Icons.person_outline_rounded,
            iconColor: AppTheme.primaryBlue,
            label: 'Full Name',
            value: user?.name.isNotEmpty == true ? user!.name : 'Not set',
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _buildInfoRow(
            icon: Icons.email_outlined,
            iconColor: const Color(0xFF0284C7),
            label: 'Email Address',
            value: user?.email.isNotEmpty == true ? user!.email : 'Not set',
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _buildInfoRow(
            icon: Icons.phone_outlined,
            iconColor: const Color(0xFF059669),
            label: 'Phone Number',
            value: phone,
            extraBadge: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Sign-in ID',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.gray600,
                ),
              ),
            ),
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _buildInfoRow(
            icon: Icons.badge_outlined,
            iconColor: const Color(0xFF7C3AED),
            label: 'Qatar ID (QID)',
            value: qatarId,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    Widget? extraBadge,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.gray500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.gray900,
                  ),
                ),
              ],
            ),
          ),
          if (extraBadge != null) extraBadge,
        ],
      ),
    );
  }

  Widget _buildCustomerDocumentsCard(BuildContext context, User? user) {
    final hasQidDoc = (user?.qatarIdDoc.isNotEmpty ?? false);
    final hasPassportDoc = ((user?.passportFrontDoc.isNotEmpty ?? false) ||
        (user?.passportBackDoc.isNotEmpty ?? false));
    final otherDocsCount = user?.otherDocs.length ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.folder_shared_rounded,
                  color: Color(0xFF0D9488),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Uploaded Documents',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.gray900,
                      ),
                    ),
                    Text(
                      'Qatar ID, Passport, and Other Files',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.gray500,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyDocumentsPage()),
                  );
                },
                child: Text(
                  'Manage',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0D9488),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildDocStatusItem('Qatar ID', hasQidDoc),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDocStatusItem('Passport', hasPassportDoc),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDocStatusItem(
                  'Other',
                  otherDocsCount > 0,
                  subLabel: otherDocsCount > 0 ? '$otherDocsCount files' : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDocStatusItem(String title, bool isUploaded, {String? subLabel}) {
    final color = isUploaded ? const Color(0xFF047857) : const Color(0xFFB45309);
    final bg = isUploaded ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB);
    final border = isUploaded ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(
            isUploaded ? Icons.check_circle_rounded : Icons.pending_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          if (subLabel != null) ...[
            const SizedBox(height: 2),
            Text(
              subLabel,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: color,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountInfoFooter(BuildContext context, User? user) {
    return Center(
      child: Text(
        'Rencomm Property SRM • Customer Portal',
        style: GoogleFonts.inter(
          fontSize: 11,
          color: AppTheme.gray400,
        ),
      ),
    );
  }
}
