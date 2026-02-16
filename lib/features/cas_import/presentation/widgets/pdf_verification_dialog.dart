import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';

/// Dialog to verify PDF password and show preview before upload
class PdfVerificationDialog extends StatefulWidget {
  final File pdfFile;
  final VoidCallback onProceed;

  const PdfVerificationDialog({
    super.key,
    required this.pdfFile,
    required this.onProceed,
  });

  @override
  State<PdfVerificationDialog> createState() => _PdfVerificationDialogState();
}

class _PdfVerificationDialogState extends State<PdfVerificationDialog> {
  final TextEditingController _passwordController = TextEditingController();
  String? _password;
  bool _showPdfPreview = false;
  bool _passwordError = false;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _verifyPassword() {
    final password = _passwordController.text.trim();
    if (password.isEmpty) {
      setState(() {
        _passwordError = true;
        _errorMessage = 'Please enter a password';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _passwordError = false;
      _errorMessage = null;
      _password = password;
      _showPdfPreview = true;
    });
  }

  void _handlePdfError(String error) {
    print('[PDF LOAD ERROR] $error');
    setState(() {
      _isLoading = false;
      _showPdfPreview = false;
      _passwordError = true;

      // Determine error type
      if (error.toLowerCase().contains('password') ||
          error.toLowerCase().contains('encrypted') ||
          error.toLowerCase().contains('invalid')) {
        _errorMessage = 'Invalid password. Please try again.';
      } else {
        _errorMessage =
            'Could not open PDF. Please check the password and try again.';
      }
      _password = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                children: [
                  Icon(
                    _showPdfPreview ? Icons.verified_user : Icons.lock_outline,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _showPdfPreview
                          ? 'Verify & Proceed'
                          : 'Enter PDF Password',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Content
            if (!_showPdfPreview) ...[
              // Password Input Section
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 20,
                          color: Colors.blue.shade600,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Enter the PDF password to preview and verify:',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _passwordController,
                      decoration: InputDecoration(
                        labelText: 'PDF Password',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                        ),
                        errorText: _passwordError ? _errorMessage : null,
                      ),
                      obscureText: _obscurePassword,
                      onSubmitted: (_) => _verifyPassword(),
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.preview),
                      label: Text(_isLoading ? 'Loading...' : 'Preview PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isLoading ? null : _verifyPassword,
                    ),
                  ],
                ),
              ),
            ] else ...[
              // PDF Preview Section
              Expanded(
                child: Column(
                  children: [
                    // Success banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.green.shade50,
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green.shade700,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Password verified! Preview the PDF below and click "Proceed" to upload.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.green.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // PDF Preview
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: PDF(
                            password: _password,
                            onError: (error) {
                              _handlePdfError(error.toString());
                            },
                            onPageError: (page, error) {
                              _handlePdfError(
                                'Page $page: ${error.toString()}',
                              );
                            },
                          ).fromPath(widget.pdfFile.path),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Action Buttons
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.grey.shade300)),
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Change'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _showPdfPreview = false;
                          _password = null;
                          _passwordController.clear();
                          _isLoading = false;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.cloud_upload, size: 20),
                        label: const Text('Proceed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          elevation: 2,
                        ),
                        onPressed: () {
                          Navigator.of(context).pop(_password);
                          widget.onProceed();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
