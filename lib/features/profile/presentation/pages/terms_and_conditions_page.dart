import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../widgets/legal_page.dart';

/// The Terms & Conditions, opened from Settings and the login page.
class TermsAndConditionsPage extends StatelessWidget {
  const TermsAndConditionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalPage(
      title: 'Terms & Conditions',
      effectiveDate: 'September 2026',
      intro:
          'Please read these Terms & Conditions ("Terms") carefully before using the PopVerse mobile application or website ("Service"). By accessing or using PopVerse, you agree to be bound by these Terms.',
      sections: [
        LegalSection(
          title: 'No-Streaming & Information Utility Notice',
          body:
              'PopVerse is an entertainment discovery and tracking utility. PopVerse DOES NOT host, stream, upload, or broadcast any movies, TV episodes, or unauthorized videos. Any trailers or video clips are embedded via official third-party APIs (e.g., YouTube) in compliance with their terms.',
        ),
        LegalSection(
          title: '1. Acceptance of Terms & Eligibility',
          body:
              'By accessing or using PopVerse, you confirm that you are at least 13 years of age (or the minimum legal age required in your jurisdiction) and possess the legal capacity to enter into these Terms. If you are under the age of majority, you may only use PopVerse with parental or guardian consent. If you do not agree to these Terms, you must discontinue using PopVerse immediately.',
        ),
        LegalSection(
          title: '2. Nature of Service',
          body:
              'PopVerse provides personalized tools to track watched shows and movies, organize watchlists, receive release notifications, calculate watch statistics, and discover entertainment recommendations. PopVerse is solely an informational tracker and is not a video-on-demand or media distribution platform.',
        ),
        LegalSection(
          title: '3. Intellectual Property & TMDB Attribution',
          body:
              '• TMDB Attribution: PopVerse uses metadata, episode information, cast details, and poster artwork provided by The Movie Database (TMDB) API. PopVerse is not endorsed, certified, or sponsored by TMDB.\n\n• Studio Rights: All movie and television titles, artwork, character names, and promotional materials remain the intellectual property and copyright of their respective studios, networks, and production companies.\n\n• PopVerse IP: The PopVerse name, logo, custom UI design, animations, source code, and original graphics are the exclusive property of PopVerse. Unauthorized copying, modification, or redistribution is strictly prohibited.',
        ),
        LegalSection(
          title: '4. User Accounts & Responsibilities',
          body:
              'You may explore PopVerse in Guest Mode or authenticate using third-party providers (e.g., Google Sign-In). If you create an account, you are responsible for maintaining the confidentiality of your credentials and for all actions taken under your account. You agree not to impersonate others, attempt unauthorized access to our servers, or use bots, scrapers, or automated tools on the platform.',
        ),
        LegalSection(
          title: '5. User-Generated Content & Conduct',
          body:
              'PopVerse enables users to submit feedback, bug reports, feature suggestions, comments, and upvotes. You grant PopVerse a worldwide, non-exclusive, royalty-free license to display and store your submissions. You agree NOT to post content that:\n• Is defamatory, abusive, harassing, threatening, or sexually explicit.\n• Infringes any third party’s intellectual property or privacy rights.\n• Contains commercial advertisements, spam, or malicious software.\n\nPopVerse reserves the right to moderate, hide, or delete any content that violates these guidelines without notice.',
        ),
        LegalSection(
          title: '6. Notifications & Device Permissions',
          body:
              'PopVerse offers episode airdate reminders, release countdowns, and service alerts via local and push notifications. You can toggle or customize notification permissions at any time through your device system settings or in-app preferences.',
        ),
        LegalSection(
          title: '7. Third-Party Services & Links',
          body:
              'Our Service integrates with trusted third-party providers including Google Sign-In, Firebase (Authentication & Firestore), Cloudinary, TMDB, and YouTube. PopVerse does not control and is not liable for third-party privacy policies, terms, or service availability.',
        ),
        LegalSection(
          title: '8. Disclaimer of Warranties',
          body:
              'PopVerse is provided on an "AS IS" and "AS AVAILABLE" basis without warranties of any kind, whether express or implied. We do not guarantee that release schedules, air dates, or metadata will always be accurate, complete, or uninterrupted. Television broadcast schedules and streaming platform licenses are subject to change by third parties without notice.',
        ),
        LegalSection(
          title: '9. Limitation of Liability',
          body:
              'To the maximum extent permitted by applicable law, PopVerse, its creators, and affiliates shall not be liable for any indirect, incidental, special, consequential, or punitive damages arising out of your use of or inability to access the Service.',
        ),
        LegalSection(
          title: '10. Modifications & Termination',
          body:
              'We reserve the right to revise these Terms periodically. Continued use of PopVerse following published changes constitutes your acceptance of the updated Terms. We may suspend or terminate accounts that breach these Terms or compromise community security.',
        ),
        LegalSection(
          title: '11. Contact & Legal Notices',
          body:
              'If you have any questions, feedback, or legal inquiries regarding these Terms & Conditions, please contact us at:\n\nEmail: ${AppConstants.supportEmail}',
        ),
      ],
    );
  }
}
