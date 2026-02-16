import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cas_gmail/core/auth/google_auth_service.dart';
import 'package:cas_gmail/core/services/gmail_service.dart';
import 'package:cas_gmail/core/models/email_data.dart';
import 'package:cas_gmail/core/utils/email_parser.dart';
import '../widgets/email_list_item.dart';
import '../widgets/email_detail_dialog.dart';
import '../widgets/pdf_verification_dialog.dart';

class CasImportScreen extends StatefulWidget {
  const CasImportScreen({super.key});

  @override
  State<CasImportScreen> createState() => _CasImportScreenState();
}

class _CasImportScreenState extends State<CasImportScreen> {
  final GoogleAuthService _authService = GoogleAuthService();
  GmailService? _gmailService;

  GoogleSignInAccount? _currentUser;
  List<EmailData> _casEmails = [];
  bool _isLoading = false;
  String? _statusMessage;
  File? _downloadedPdf;

  @override
  void initState() {
    super.initState();
    _authService.init();
    _authService.onCurrentUserChanged.listen((account) {
      setState(() {
        _currentUser = account;
        if (account != null && _authService.authenticatedClient != null) {
          _gmailService = GmailService(_authService.authenticatedClient!);
        } else {
          _gmailService = null;
          _casEmails.clear();
          _downloadedPdf = null;
        }
      });
    });

    // Listen for authenticated client changes (fixes race condition)
    _authService.authClientNotifier.addListener(_onAuthClientChanged);
  }

  @override
  void dispose() {
    _authService.authClientNotifier.removeListener(_onAuthClientChanged);
    super.dispose();
  }

  void _onAuthClientChanged() {
    if (mounted) {
      setState(() {
        final client = _authService.authClientNotifier.value;
        if (client != null) {
          _gmailService = GmailService(client);
          print(
            '[UI DEBUG] GmailService initialized with authenticated client.',
          );
        } else {
          _gmailService = null;
        }
      });
    }
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);
    try {
      await _authService.signIn();
    } catch (error) {
      _showError('Sign in failed: $error');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignOut() => _authService.signOut();

  Future<void> _searchCasEmails() async {
    print('\n[UI DEBUG] _searchCasEmails called');
    print('[UI DEBUG] _gmailService: ${_gmailService.runtimeType}');
    if (_gmailService == null) return;
    print('[UI DEBUG] _currentUser: ${_currentUser?.email}');
    print('\n[UI DEBUG] User tapped "Find CAS Emails"');
    print('[UI DEBUG] Starting search process...');

    setState(() {
      _isLoading = true;
      _statusMessage = 'Searching for CAS emails...';
      _casEmails = [];
    });

    try {
      print('[UI DEBUG] Calling GmailService.searchCasEmails()...');
      final messages = await _gmailService!.searchCasEmails();
      print('[UI DEBUG] Service returned ${messages.length} messages');

      // Parse messages into EmailData objects
      final emails = <EmailData>[];
      for (var message in messages) {
        final emailData = EmailParser.parseMessage(message);
        if (emailData != null) {
          emails.add(emailData);
        }
      }

      if (emails.isEmpty) {
        _showError('No CAS emails found from CAMS/KFintech');
      } else {
        setState(() {
          _casEmails = emails;
          _statusMessage = 'Found ${emails.length} CAS emails';
        });
      }
    } catch (e) {
      print('[UI DEBUG] Search failed with error: $e');
      _showError('Search failed: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _downloadPdf(String messageId) async {
    if (_gmailService == null) return;

    print('\n[UI DEBUG] User tapped Download for message ID: $messageId');

    setState(() {
      _isLoading = true;
      _statusMessage = 'Downloading PDF attachment...';
    });

    try {
      print(
        '[UI DEBUG] Calling GmailService.downloadCasAttachment($messageId)...',
      );
      final file = await _gmailService!.downloadCasAttachment(messageId);
      if (file != null) {
        setState(() {
          _downloadedPdf = file;
          _statusMessage = 'Downloaded: ${file.path.split('/').last}';
        });
        _showSuccess('PDF downloaded successfully!');
      } else {
        _showError('No PDF attachment found in this email');
      }
    } catch (e) {
      print('[UI DEBUG] Download failed with error: $e');
      _showError('Download failed: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showEmailDetail(EmailData email) {
    showDialog(
      context: context,
      builder: (context) => EmailDetailDialog(
        email: email,
        onDownload: () => _downloadPdf(email.id),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
    setState(() => _statusMessage = message);
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CAS Import POC'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          if (_currentUser != null)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _handleSignOut,
            ),
        ],
      ),
      body: Column(
        children: [
          // Top action bar
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_currentUser == null)
                  ElevatedButton.icon(
                    icon: const Icon(Icons.login),
                    label: const Text('Connect Gmail'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _isLoading ? null : _handleSignIn,
                  )
                else ...[
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundImage: _currentUser!.photoUrl != null
                            ? NetworkImage(_currentUser!.photoUrl!)
                            : null,
                        child: _currentUser!.photoUrl == null
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentUser!.displayName ?? 'User',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              _currentUser!.email,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.search),
                    label: const Text('Find CAS Emails'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _isLoading ? null : _searchCasEmails,
                  ),
                ],

                if (_isLoading) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],

                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color:
                          _statusMessage!.contains('failed') ||
                              _statusMessage!.contains('Error')
                          ? Colors.red
                          : Colors.blue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),

          // Email List
          Expanded(
            child: _casEmails.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.mail_outline,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _currentUser == null
                              ? 'Connect Gmail to search for CAS emails'
                              : 'No CAS emails found yet',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _casEmails.length,
                    itemBuilder: (context, index) {
                      final email = _casEmails[index];
                      return EmailListItem(
                        email: email,
                        onTap: () => _showEmailDetail(email),
                        onDownload: () => _downloadPdf(email.id),
                      );
                    },
                  ),
          ),

          // Downloaded File Info
          if (_downloadedPdf != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border(top: BorderSide(color: Colors.green.shade200)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Downloaded File:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _downloadedPdf!.path.split('/').last,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Verify & Upload to Backend'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      // Show PDF verification dialog
                      final password = await showDialog<String>(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => PdfVerificationDialog(
                          pdfFile: _downloadedPdf!,
                          onProceed: () {
                            // This will be called after password verification
                            print('[UI DEBUG] User confirmed upload');
                            print(
                              '[UI DEBUG] PDF verified and ready to upload',
                            );
                          },
                        ),
                      );

                      // If user confirmed (returned password), proceed with mock upload
                      if (password != null && password.isNotEmpty) {
                        _showSuccess(
                          'Mock Upload Successful! Password: ${password.substring(0, 2)}***',
                        );
                        print('[MOCK UPLOAD] PDF: ${_downloadedPdf!.path}');
                        print('[MOCK UPLOAD] Password: $password');
                      }
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
