import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../widgets/legal_page.dart';

/// The Privacy Policy, opened from Settings and the login page.
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalPage(
      title: 'Privacy Policy',
      effectiveDate: 'December 2026',
      intro:
          'PopVerse respects your privacy and is committed to protecting your personal data. This Privacy Policy explains what data we collect, why we collect it, how it is secured, and your legal rights under GDPR, CCPA/CPRA, and relevant privacy frameworks.',
      sections: [
        LegalSection(
          title: 'Our Core Privacy Principles',
          body:
              '• We DO NOT sell, rent, or monetize your personal data.\n• We DO NOT track you across third-party websites or apps.\n• Your watchlists, history, and library items belong entirely to you.',
        ),
        LegalSection(
          title: '1. Information We Collect',
          body:
              'We collect minimal information necessary to deliver and personalize your experience:\n\n'
              '• Account & Identity: When you sign in (e.g., via Google Sign-In or Firebase), we store your unique User ID (UID), email address, display name, and avatar URL.\n\n'
              '• Watchlist & Library Data: Movies and TV shows you save, mark as watched, episode progress, ratings, and watch streak metrics.\n\n'
              '• User Feedback & Submissions: Bug reports, feedback messages, community comments, votes, and user-uploaded screenshots.\n\n'
              '• Technical & Device Diagnostics: App version, operating system (iOS or Android), and anonymous error logs to resolve crashes.\n\n'
              '• What We Never Collect: We never collect payment card details, national IDs, biometric scans, or continuous GPS location.',
        ),
        LegalSection(
          title: '2. How We Use Your Information',
          body:
              'Your information is used strictly to provide, maintain, and enhance the Service:\n\n'
              '• Cloud Synchronization: Syncing your watch history, watchlist, and ratings securely across your devices.\n\n'
              '• Release Alerts: Sending timely reminders when new episodes air or movies premiere.\n\n'
              '• Viewing Insights: Computing your watch hours, streak records, and personalized genre statistics.\n\n'
              '• App Reliability: Identifying performance bottlenecks, resolving app crashes, and investigating bug reports.',
        ),
        LegalSection(
          title: '3. Third-Party Services & Infrastructure',
          body:
              'We collaborate with trusted industry providers to operate our platform:\n\n'
              '• Google Firebase (Authentication & Cloud Firestore): Manages secure user authentication, real-time database storage, and encryption.\n\n'
              '• The Movie Database (TMDB): Powers media search, descriptions, cast listings, and posters via public APIs.\n\n'
              '• Cloudinary: Provides secure, encrypted cloud hosting for user-submitted feedback images.\n\n'
              '• YouTube API Services: Enables in-app streaming of official movie and TV trailers.\n\n'
              '• Web3Forms: Transmits automated admin alerts for user-submitted feedback.\n\n'
              'All third-party partners are vetted to comply with international data security and privacy standards.',
        ),
        LegalSection(
          title: '4. Data Security & Encryption',
          body:
              'We enforce strict technical and organizational safeguards to protect your data:\n\n'
              '• Encryption in Transit: All network communications use modern TLS/SSL (HTTPS) encryption protocols.\n\n'
              '• Encryption at Rest: User records and watchlists are stored with AES-256 encryption in Google Cloud Firestore.\n\n'
              '• Access Controls: Granular Firestore security rules restrict write and read access so only you can access and modify your private library.\n\n'
              '• Secure Media: Uploaded images are routed via unsigned, restricted upload presets without exposing private backend credentials on client devices.',
        ),
        LegalSection(
          title: '5. Data Retention & Deletion Rights',
          body:
              'We retain your personal data only as long as your account remains active. You maintain full ownership and control of your data:\n\n'
              '• Get a Copy of Your Data: You can ask for a copy of your watchlist and watch history at any time by emailing ${AppConstants.supportEmail}.\n\n'
              '• Account Deletion: You can permanently delete your account and all associated records (library, watch history, lists, achievements, and your feedback posts, comments and votes) directly from the Settings page or by contacting ${AppConstants.supportEmail}. Images attached to feedback posts are stored with our image host and are removed on request to the same address. Deletion is irrevocable and permanently purges your data.',
        ),
        LegalSection(
          title: '6. Your Privacy Rights (GDPR & CCPA)',
          body:
              'Depending on your location, you hold statutory rights regarding your personal information:\n\n'
              '• Right to Access: Request a copy of the personal information we hold about you.\n'
              '• Right to Rectification: Correct inaccurate or incomplete account information.\n'
              '• Right to Erasure: Request complete deletion of your data.\n'
              '• Right to Data Portability: Receive your data in a structured, machine-readable format.\n'
              '• Right to Object / Restrict: Opt out of non-essential communications or data processing.\n\n'
              'To exercise any of these rights, simply email ${AppConstants.supportEmail}. We respond to all verified requests within 30 days without charge.',
        ),
        LegalSection(
          title: "7. Children's Privacy Protection",
          body:
              'PopVerse is not targeted toward or designed for children under 13 years of age (or under 16 in the EEA). We do not knowingly collect personal data from minors. If you believe that a child has provided us with personal information without parental consent, please contact us immediately, and we will promptly remove the information from our servers.',
        ),
        LegalSection(
          title: '8. Policy Updates & Contact Information',
          body:
              'We may update this Privacy Policy periodically to reflect new product features or statutory regulations. Any revisions will be published with an updated "Effective Date" at the top of this page.\n\n'
              'If you have questions, concerns, or requests regarding this Privacy Policy, please contact our Data Protection team:\n\n'
              'Email: ${AppConstants.supportEmail}',
        ),
      ],
    );
  }
}
