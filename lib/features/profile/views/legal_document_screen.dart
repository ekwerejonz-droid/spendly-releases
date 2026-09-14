import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// A single section of a legal document: a heading followed by body text.
class LegalSection {
  final String heading;
  final String body;

  const LegalSection({required this.heading, required this.body});
}

/// Generic full-screen, scrollable layout for a legal document (Privacy
/// Policy, Terms of Service, etc.). Renders a title, an optional "last
/// updated" line, and a list of heading/body sections with a back button.
class LegalDocumentScreen extends StatelessWidget {
  final String title;
  final String lastUpdated;
  final String intro;
  final List<LegalSection> sections;

  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.lastUpdated,
    required this.intro,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Last updated: $lastUpdated',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: secondaryTextColor,
                  ),
            ),
            const SizedBox(height: 20),
            Text(
              intro,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 24),
            for (final section in sections) ...[
              Text(
                section.heading,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                section.body,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                    ),
              ),
              const SizedBox(height: 24),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
