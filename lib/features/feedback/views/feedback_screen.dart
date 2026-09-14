import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_logger.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  // Formspree accepts up to 10k characters per field and silently drops
  // anything longer, so cap the outgoing message well under that limit.
  static const int _formspreeMessageMaxLength = 5000;

  // Hard cap on the message input in the UI. Stays under the Firestore rule's
  // 5000-char limit on `feedback.message` so a submission can never be
  // rejected for length.
  static const int _messageMaxLength = 500;

  late TextEditingController _messageController;
  late TextEditingController _emailController;
  String _selectedType = 'General Feedback';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _emailController = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.email ?? '',
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    // Validate: type selected + message >= 10 chars
    if (_selectedType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a feedback type')),
      );
      return;
    }

    final messageText = _messageController.text.trim();
    if (messageText.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feedback must be at least 10 characters'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final uid = currentUser?.uid;

      // Email is optional. Persist exactly what the user typed — an empty
      // string when blank, never null, so the Firestore document is always
      // well-formed. Formspree, however, silently rejects a submission whose
      // `email` field is not a syntactically valid address, so it gets a
      // placeholder fallback instead.
      final rawEmail = _emailController.text.trim();
      final formspreeEmail =
          rawEmail.isEmpty ? 'anonymous@spendly.app' : rawEmail;

      // Save to Firestore
      await FirebaseFirestore.instance.collection('feedback').add({
        'userId': uid,
        'userEmail': rawEmail,
        'type': _selectedType,
        'message': messageText,
        'createdAt': FieldValue.serverTimestamp(),
        'appVersion': '1.0.0',
        'platform': kIsWeb ? 'web' : 'mobile',
      });

      // POST to Formspree (wrap in try/catch - if fails, continue anyway).
      // Truncate the message so a long entry never exceeds Formspree's
      // per-field limit and get dropped.
      try {
        final truncatedMessage = messageText.length > _formspreeMessageMaxLength
            ? messageText.substring(0, _formspreeMessageMaxLength)
            : messageText;

        final response = await http.post(
          Uri.parse('https://formspree.io/f/mvkoqnkn'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'email': formspreeEmail,
            'subject': 'Spendly Feedback: $_selectedType',
            // Privacy: do not send UID or other identifiers to a third party.
            'message': '$_selectedType\n\n$truncatedMessage',
          }),
        );

        // Surface non-2xx responses in debug logs — a rejected submission
        // otherwise looks identical to a successful one.
        if (response.statusCode < 200 || response.statusCode >= 300) {
          AppLogger.error(
            'Formspree submission rejected with status '
            '${response.statusCode}: ${response.body}',
          );
        }
      } on Exception catch (e) {
        // The feedback is already saved in Firestore, so a Formspree failure
        // must not fail the submission for the user.
        AppLogger.error('Formspree submission failed', error: e);
      }

      if (!mounted) return;

      // Show SnackBar: "Thanks for your feedback! 🙏"
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thanks for your feedback! 🙏'),
          backgroundColor: AppColors.success,
        ),
      );

      // Clear form and reset _selectedType
      _messageController.clear();
      _emailController.text =
          FirebaseAuth.instance.currentUser?.email ?? '';
      setState(() => _selectedType = 'General Feedback');

      // Navigate back after a brief delay
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Feedback'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Feedback type chips
            Text(
              'Feedback Type',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                _buildChip(context, '🐛 Bug Report', 'Bug Report'),
                _buildChip(context, '✨ Feature Request', 'Feature Request'),
                _buildChip(context, '💬 General Feedback', 'General Feedback'),
              ],
            ),
            const SizedBox(height: 24),

            // Message field
            Text(
              'Describe your feedback',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _messageController,
              maxLines: 5,
              maxLength: _messageMaxLength,
              buildCounter: (
                context, {
                required currentLength,
                required isFocused,
                maxLength,
              }) {
                final remaining =
                    (maxLength ?? _messageMaxLength) - currentLength;
                return Text(
                  '$remaining characters remaining',
                  style: Theme.of(context).textTheme.bodySmall,
                );
              },
              decoration: InputDecoration(
                hintText:
                    'Please describe your feedback in detail (at least 10 characters)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
              validator: (value) {
                if (value == null || value.trim().length < 10) {
                  return 'Feedback must be at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Email field
            Text(
              'Your email (optional)',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'your.email@example.com',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 32),

            // Submit button
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF6C47FF), Color(0xFF00D4AA)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Submit Feedback',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(BuildContext context, String label, String type) {
    final isSelected = _selectedType == type;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _selectedType = type;
          }
        });
      },
      backgroundColor: Colors.transparent,
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
      side: BorderSide(
        color: isSelected ? AppColors.primary : Colors.grey[300]!,
        width: isSelected ? 2 : 1,
      ),
    );
  }
}
