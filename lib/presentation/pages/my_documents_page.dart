import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/di/injection_container.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../core/network/api_client.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/auth/auth_event.dart';
import '../../core/constants/api_constants.dart';

class MyDocumentsPage extends StatefulWidget {
  const MyDocumentsPage({super.key});

  @override
  State<MyDocumentsPage> createState() => _MyDocumentsPageState();
}

class _MyDocumentsPageState extends State<MyDocumentsPage> {
  bool isLoading = true;
  bool isUploading = false;
  String? error;
  List<Map<String, String>> documents = [];
  String? selectedDocType = 'qatarIdDoc';

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        final user = authState.user;

        if (user.role == 'customer') {
          // Customer: Load documents from AuthRepository or current user
          final authRepo = getIt<AuthRepository>();
          final userResult = await authRepo.getCurrentUser();
          
          userResult.fold(
            (failure) {
              // Fallback to state user
              _populateFromUser(user);
            },
            (freshUser) {
              _populateFromUser(freshUser);
            },
          );
        } else {
          // Tenant: Load from TenantRepository
          final tenantRepo = TenantRepository(getIt<ApiClient>());
          final result = await tenantRepo.getTenantById(user.id);
          if (mounted) {
            setState(() {
              documents = [];
              if (result.passportFrontImages != null) {
                for (var img in result.passportFrontImages!) {
                  documents.add({
                    'type': 'Passport Front',
                    'key': 'passportFrontDoc',
                    'url': img,
                  });
                }
              }
              if (result.passportBackImages != null) {
                for (var img in result.passportBackImages!) {
                  documents.add({
                    'type': 'Passport Back',
                    'key': 'passportBackDoc',
                    'url': img,
                  });
                }
              }
              if (result.qatarIdImages != null) {
                for (var img in result.qatarIdImages!) {
                  documents.add({
                    'type': 'Qatar ID (QID)',
                    'key': 'qatarIdDoc',
                    'url': img,
                  });
                }
              }
              isLoading = false;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            error = 'Please log in to view documents';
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

  void _populateFromUser(dynamic user) {
    if (!mounted) return;
    final List<Map<String, String>> docs = [];

    for (var img in (user.qatarIdDoc as List<String>? ?? [])) {
      docs.add({
        'type': 'Qatar ID (QID)',
        'key': 'qatarIdDoc',
        'url': img,
      });
    }
    for (var img in (user.passportFrontDoc as List<String>? ?? [])) {
      docs.add({
        'type': 'Passport Front',
        'key': 'passportFrontDoc',
        'url': img,
      });
    }
    for (var img in (user.passportBackDoc as List<String>? ?? [])) {
      docs.add({
        'type': 'Passport Back',
        'key': 'passportBackDoc',
        'url': img,
      });
    }
    for (var img in (user.otherDocs as List<String>? ?? [])) {
      docs.add({
        'type': 'Other Document',
        'key': 'otherDocs',
        'url': img,
      });
    }

    setState(() {
      documents = docs;
      isLoading = false;
    });
  }

  Future<void> _uploadDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);

      setState(() {
        isUploading = true;
      });
      if (!mounted) return;

      try {
        final authState = context.read<AuthBloc>().state;
        if (authState is AuthAuthenticated) {
          final user = authState.user;

          if (user.role == 'customer') {
            final authRepo = getIt<AuthRepository>();
            final uploadResult = await authRepo.uploadCustomerDocuments({
              selectedDocType!: [file],
            });

            uploadResult.fold(
              (failure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Upload failed: ${failure.message}'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              (updatedUser) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      selectedDocType == 'qatarIdDoc'
                          ? 'Qatar ID document submitted for Super Admin verification.'
                          : 'Document uploaded successfully',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
                // Refresh auth bloc so profile has updated documents
                context.read<AuthBloc>().add(const AuthGetCurrentUser());
              },
            );
          } else {
            final tenantRepo = TenantRepository(getIt<ApiClient>());
            await tenantRepo.uploadDocuments(user.id, {
              selectedDocType!: [file],
            });

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Document uploaded successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }

          await _loadDocuments();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Upload error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            isUploading = false;
          });
        }
      }
    }
  }

  Future<void> _deleteDocument(String key, String url) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('Are you sure you want to remove this document?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => isUploading = true);

    try {
      final authBloc = context.read<AuthBloc>();
      final authState = authBloc.state;
      if (authState is AuthAuthenticated && authState.user.role == 'customer') {
        final authRepo = getIt<AuthRepository>();
        await authRepo.deleteCustomerDocument(docType: key, url: url);
        if (mounted) {
          authBloc.add(const AuthGetCurrentUser());
        }
      }
      await _loadDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document removed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  void _showUploadDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.upload_file_rounded, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Upload Document'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select document type:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedDocType,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(
                            value: 'qatarIdDoc',
                            child: Row(
                              children: [
                                Icon(Icons.badge_outlined, size: 20, color: Colors.teal),
                                SizedBox(width: 8),
                                Text('Qatar ID (QID)'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'passportFrontDoc',
                            child: Row(
                              children: [
                                Icon(Icons.book_online_outlined, size: 20, color: Colors.indigo),
                                SizedBox(width: 8),
                                Text('Passport Front'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'passportBackDoc',
                            child: Row(
                              children: [
                                Icon(Icons.menu_book_outlined, size: 20, color: Colors.indigo),
                                SizedBox(width: 8),
                                Text('Passport Back'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'otherDocs',
                            child: Row(
                              children: [
                                Icon(Icons.description_outlined, size: 20, color: Colors.orange),
                                SizedBox(width: 8),
                                Text('Other Document'),
                              ],
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedDocType = value;
                          });
                          setState(() {
                            selectedDocType = value;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Accepted formats: PDF, JPG, PNG (Max 50MB)',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.file_upload_outlined, size: 18),
                  label: const Text('Select File'),
                  onPressed: () {
                    Navigator.pop(context);
                    _uploadDocument();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatFileUrl(String rawUrl) {
    if (rawUrl.isEmpty) return '';
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    final cleanPath = rawUrl.startsWith('/') ? rawUrl : '/$rawUrl';
    return '${ApiConstants.serverUrl}$cleanPath';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Documents'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: isLoading || isUploading ? null : _loadDocuments,
          ),
        ],
      ),
      body: Stack(
        children: [
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
                          const SizedBox(height: 12),
                          Text(error!, style: TextStyle(color: theme.colorScheme.error)),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadDocuments,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : documents.isEmpty
                      ? _buildEmptyState(theme)
                      : ListView.separated(
                          padding: const EdgeInsets.all(20.0),
                          itemCount: documents.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final doc = documents[index];
                            final title = doc['type'] ?? 'Document';
                            final key = doc['key'] ?? '';
                            final rawUrl = doc['url'] ?? '';
                            final fileUrl = _formatFileUrl(rawUrl);

                            return _buildDocumentCard(
                              context,
                              title,
                              key,
                              rawUrl,
                              fileUrl,
                            );
                          },
                        ),
          if (isUploading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Uploading document...',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isUploading ? null : _showUploadDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Upload Document'),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.folder_open_rounded,
                size: 48,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Documents Uploaded',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload your Qatar ID, Passport (front & back), or other documents to complete your profile verification.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Upload First Document'),
              onPressed: _showUploadDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentCard(
    BuildContext context,
    String title,
    String key,
    String rawUrl,
    String fileUrl,
  ) {
    final theme = Theme.of(context);
    final isPdf = fileUrl.toLowerCase().endsWith('.pdf');

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isPdf
                ? Colors.red.withValues(alpha: 0.1)
                : theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
            color: isPdf ? Colors.red : theme.colorScheme.primary,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            rawUrl.split('/').last,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.open_in_new_rounded, size: 20),
              tooltip: 'View Document',
              onPressed: () async {
                if (fileUrl.isNotEmpty) {
                  final uri = Uri.parse(fileUrl);
                  try {
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    } else {
                      await launchUrl(uri);
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not open document: $e')),
                      );
                    }
                  }
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
              tooltip: 'Delete',
              onPressed: () => _deleteDocument(key, rawUrl),
            ),
          ],
        ),
      ),
    );
  }
}
