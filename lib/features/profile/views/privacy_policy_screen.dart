import 'package:flutter/material.dart';
import 'legal_document_screen.dart';

/// Privacy Policy for Spendly. Content is generic boilerplate suitable for a
/// personal expense tracker; replace the contact placeholder before release.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentScreen(
      title: 'Privacy Policy',
      lastUpdated: 'September 5, 2026',
      intro:
          'Spendly ("we", "our", or "the app") is a personal expense tracking '
          'application. This Privacy Policy explains what information we '
          'collect, how we use and store it, and the choices you have. By '
          'using Spendly, you agree to the practices described below.',
      sections: [
        LegalSection(
          heading: 'Data Security & Encryption',
          body:
              'Your privacy and data security are our highest priority.\n'
              'All data stored in Spendly is fully encrypted and completely\n'
              'private to you.\n\n'
              'Encryption Standards:\n'
              '- Data in Transit: TLS 1.3 - same standard used by banks\n'
              '- Data at Rest: AES-256 - military-grade encryption\n'
              '- Authentication: Firebase Authentication, passwords never\n'
              '  stored in plain text\n'
              '- Local Storage: Platform-level device encryption\n\n'
              'What This Means For You:\n'
              '- Your data is visible ONLY to you\n'
              '- Spendly cannot read your personal financial data\n'
              '- In a breach, data remains unreadable due to AES-256\n'
              '- You can delete all data anytime via Profile > Account Management',
        ),
        LegalSection(
          heading: '1. Information We Collect',
          body:
              'We collect only the information needed to provide the app\'s '
              'features:\n\n'
              '• Account details: the email address you use to sign in.\n'
              '• Financial data: the expenses, budgets, and recurring items '
              'you choose to record, including amounts, categories, '
              'descriptions, dates, and currencies.\n'
              '• Preferences: settings such as your selected display currency '
              'and light or dark theme.\n\n'
              'We do not collect data from third-party sources and we do not '
              'ask for bank credentials or card numbers.',
        ),
        LegalSection(
          heading: '2. How We Store Your Data',
          body:
              'Your data is stored in Google Firebase and Cloud Firestore, '
              'which sync your records across your devices. A copy is also '
              'cached on your device for offline access; this local cache is '
              'encrypted using a key held in your device\'s secure keystore. '
              'Data in transit is protected using industry-standard encryption '
              '(HTTPS/TLS).',
        ),
        LegalSection(
          heading: '3. How We Use Your Data',
          body:
              'We use your information solely to operate the app: to store and '
              'display your expenses and budgets, calculate summaries and '
              'trends, convert amounts into your chosen currency, and keep '
              'your data in sync. We do not use your financial data for '
              'advertising or profiling.',
        ),
        LegalSection(
          heading: '4. We Never Sell Your Data',
          body:
              'We do not sell, rent, or trade your personal or financial data '
              'to anyone. We do not share your data with third parties except '
              'the infrastructure providers strictly required to run the app '
              '(such as Firebase), and only to the extent needed to deliver '
              'the service to you.',
        ),
        LegalSection(
          heading: '5. Deleting Your Account and Data',
          body:
              'You are in control of your data. You can delete individual '
              'expenses and budgets at any time from within the app. You may '
              'also request deletion of your entire account, which permanently '
              'removes your stored records from our systems. Once deleted, '
              'this information cannot be recovered.',
        ),
        LegalSection(
          heading: '6. Data Retention',
          body:
              'We keep your data only for as long as your account is active or '
              'as needed to provide the service.\n\n'
              'ACCOUNT DEACTIVATION:\n'
              'If you choose to disable your account, your personal data and '
              'expense history will be retained securely for a period of 60 '
              'days from the date of deactivation. During this period, you may '
              'reactivate your account and all data will be restored. After 60 '
              'days, all data associated with your account will be permanently '
              'and irreversibly deleted from our servers.\n\n'
              'ACCOUNT DELETION:\n'
              'If you choose to permanently delete your account, all your '
              'personal data, expense history, income records, budget '
              'settings, and account information will be immediately and '
              'permanently deleted from our systems. This action is '
              'irreversible and cannot be undone. We do not retain any copies '
              'of your data after account deletion.',
        ),
        LegalSection(
          heading: '7. Children\'s Privacy',
          body:
              'Spendly is not directed to children under the age of 13, and we '
              'do not knowingly collect personal information from them. If you '
              'believe a child has provided us with data, please contact us so '
              'we can remove it.',
        ),
        LegalSection(
          heading: '8. Changes to This Policy',
          body:
              'We may update this Privacy Policy from time to time. When we do, '
              'we will revise the "Last updated" date above. Continued use of '
              'the app after changes take effect constitutes acceptance of the '
              'updated policy.',
        ),
        LegalSection(
          heading: '9. Contact Us',
          body:
              'If you have questions or requests regarding this Privacy Policy '
              'or your data, contact us at:\n\n'
              'Spendly Support\n'
              'Email: privacy@spendly.example.com\n\n'
              '(Replace this placeholder with your official contact details '
              'before publishing.)',
        ),
      ],
    );
  }
}
