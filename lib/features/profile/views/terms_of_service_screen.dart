import 'package:flutter/material.dart';
import 'legal_document_screen.dart';

/// Terms of Service for Spendly. Content is generic boilerplate suitable for a
/// personal expense tracker; replace the governing-law and contact
/// placeholders before release.
class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentScreen(
      title: 'Terms of Service',
      lastUpdated: 'September 5, 2026',
      intro:
          'These Terms of Service ("Terms") govern your use of Spendly, a '
          'personal expense tracking application. By creating an account or '
          'using the app, you agree to these Terms. Please read them '
          'carefully.',
      sections: [
        LegalSection(
          heading: 'Data Security & Your Privacy Rights',
          body:
              'Spendly takes your data security seriously.\n\n'
              'Encryption & Security:\n'
              '- Data in transit: TLS 1.3 protocol\n'
              '- Data at rest: AES-256 encryption\n'
              '- Passwords never stored in plain text (Firebase Auth)\n\n'
              'Data Privacy:\n'
              '- Your financial data is private and accessible only to you\n'
              '- Spendly does not sell or share your data\n'
              '- No advertisements or third-party data access\n'
              '- Your data is not used to train AI models\n\n'
              'Your Rights:\n'
              '- Delete your data anytime via Profile\n'
              '- Account deactivation retains data 60 days then deletes\n'
              '- Account deletion immediately removes all data\n'
              '- Contact us via Send Feedback for data requests',
        ),
        LegalSection(
          heading: '1. Provided "As Is"',
          body:
              'Spendly is provided on an "as is" and "as available" basis, '
              'without warranties of any kind, whether express or implied. We '
              'do not guarantee that the app will be uninterrupted, error-free, '
              'or that any calculations, totals, or currency conversions will '
              'be accurate or complete. Your use of the app is at your own '
              'risk.',
        ),
        LegalSection(
          heading: '2. Your Financial Data Is Your Responsibility',
          body:
              'You are solely responsible for the accuracy and completeness of '
              'the data you enter, including expense amounts, categories, and '
              'currencies. Spendly is a record-keeping tool; it is your '
              'responsibility to verify your own figures and to keep your own '
              'backups where appropriate. We are not liable for any loss '
              'arising from inaccurate data entry or reliance on the app\'s '
              'summaries.',
        ),
        LegalSection(
          heading: '3. No Financial Advice',
          body:
              'Spendly does not provide financial, investment, tax, accounting, '
              'or legal advice. Any figures, trends, or summaries shown in the '
              'app are for informational and personal budgeting purposes only. '
              'You should consult a qualified professional before making '
              'financial decisions. Nothing in the app should be interpreted '
              'as a recommendation.',
        ),
        LegalSection(
          heading: '4. Acceptable Use',
          body:
              'You agree to use Spendly only for lawful, personal purposes and '
              'not to misuse the service, attempt to gain unauthorized access '
              'to it, interfere with its operation, or use it in a way that '
              'could harm other users or the underlying infrastructure.',
        ),
        LegalSection(
          heading: '5. Account Termination',
          body:
              'You may stop using Spendly and delete your account at any time. '
              'We may suspend or terminate your access if you violate these '
              'Terms, misuse the service, or where required to protect the app '
              'or its users. Upon termination, your right to use the app ends. '
              'You may request deletion of your data as described in our '
              'Privacy Policy.',
        ),
        LegalSection(
          heading: '6. Data Retention Policy',
          body:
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
          heading: '7. Limitation of Liability',
          body:
              'To the fullest extent permitted by law, Spendly and its '
              'operators will not be liable for any indirect, incidental, '
              'special, or consequential damages, or for any loss of data, '
              'profits, or savings, arising out of or related to your use of '
              'the app.',
        ),
        LegalSection(
          heading: '8. Changes to These Terms',
          body:
              'We may update these Terms from time to time. When we do, we '
              'will revise the "Last updated" date above. Your continued use '
              'of the app after changes take effect constitutes acceptance of '
              'the revised Terms.',
        ),
        LegalSection(
          heading: '9. Governing Law',
          body:
              'These Terms are governed by and construed in accordance with '
              'the laws of [Your Jurisdiction], without regard to its conflict '
              'of law provisions. Any disputes arising under these Terms shall '
              'be subject to the exclusive jurisdiction of the courts located '
              'in [Your Jurisdiction].\n\n'
              '(Replace the jurisdiction placeholders with your governing law '
              'before publishing.)',
        ),
        LegalSection(
          heading: '10. Contact Us',
          body:
              'If you have questions about these Terms, contact us at:\n\n'
              'Spendly Support\n'
              'Email: support@spendly.example.com\n\n'
              '(Replace this placeholder with your official contact details '
              'before publishing.)',
        ),
      ],
    );
  }
}
