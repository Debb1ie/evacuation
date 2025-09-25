import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

// Move the build method and all logic into the State class
class _WelcomePageState extends State<WelcomePage> {
  // A loading flag for the Google button
  bool _isGoogleLoading = false;

  // Helper method to show Privacy Policy modal
  void _showPrivacyPolicyModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.8,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Privacy Policy',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      '''Privacy Policy for HydroCast
Effective Date: September 24, 2025

Introduction
This Privacy Policy describes how HydroCast, developed and operated by students at the Polytechnic University of the Philippines (PUP), collects, uses, discloses, and protects your personal information. HydroCast is a mobile application designed to provide water-level forecasting, notifications, and evacuation guidance primarily for users in the Philippines. We are committed to protecting your privacy and complying with applicable data protection laws, including the Data Privacy Act of 2012 (Republic Act No. 10173) in the Philippines and, where relevant, the General Data Protection Regulation (GDPR) (EU) 2016/679 for any users who may fall under its jurisdiction.

By using HydroCast, you consent to the practices described in this Privacy Policy. If you do not agree with these terms, please do not use the app. We may update this policy from time to time; changes will be posted within the app, and your continued use constitutes acceptance of the revised policy.

Contact Information
For questions or concerns about this Privacy Policy, contact the developer at: [Your Email Address or Contact Method – Placeholder; please replace with actual details]. As a student project at PUP, HydroCast is not affiliated with any commercial entity.

Information We Collect
We collect the following types of information to provide and improve our services:

Personal Information: This includes data you provide during signup or use, such as your name, email address, and any other identifiers you voluntarily submit. We do not require personal information for basic app functionality but may collect it for features like personalized notifications.

Location Data: To deliver accurate forecasting, notifications, and evacuation guidance, we collect precise or approximate location data from your device's GPS, IP address, or other sensors. This data is only accessed with your explicit permission and is used solely for app features related to water-level monitoring in the Philippines.

Device and Usage Information: We automatically collect data such as device type, operating system, app version, unique device identifiers, and usage patterns (e.g., session duration, features accessed). This helps us troubleshoot issues and enhance the app.

Third-Party Integrations: HydroCast integrates with third-party APIs (e.g., weather services like Open-Meteo or local sources from PAGASA/MMDA) to fetch forecasting data. These integrations may involve sharing limited, anonymized data (e.g., location queries) with these providers. We do not control third-party practices and encourage you to review their privacy policies.

We do not collect sensitive personal data (e.g., health, racial, or biometric information) unless explicitly required for emergency features, and only with your consent.

How We Use Your Information
Your information is used for the following purposes:

To provide core app features, including water-level forecasting, real-time notifications, and evacuation route guidance tailored to Philippine locations.

To improve app performance, such as analyzing usage trends to refine algorithms or fix bugs.

To communicate with you, such as sending service updates or responding to inquiries.

For security and compliance, including detecting fraud or unauthorized access.

Under the Data Privacy Act of 2012, we process data based on your consent, legitimate interests (e.g., app functionality), or legal obligations. For GDPR compliance, processing is based on consent (Article 6(1)(a)) or legitimate interests (Article 6(1)(f)), with safeguards for data minimization and purpose limitation.

Sharing and Disclosure of Information
We do not sell your personal information. Sharing occurs only in these limited cases:

With third-party API providers (e.g., for weather data) as necessary for app functionality. These providers are bound by their own privacy obligations.

With service providers (e.g., cloud hosting) who assist in app operations, under strict confidentiality agreements.

If required by law, such as in response to a court order or regulatory request under the Data Privacy Act of 2012 or GDPR.

In the event of a merger, acquisition, or asset sale involving HydroCast (though as a student project, this is unlikely).

Data Security
We implement reasonable technical and organizational measures to protect your data, including encryption for location data and secure storage practices. However, no system is completely secure, and we cannot guarantee absolute protection against breaches. In case of a data breach, we will notify affected users as required by the Data Privacy Act of 2012 (Section 20) or GDPR (Articles 33-34).

Data Retention
We retain your information only as long as necessary for the purposes outlined, typically no longer than 2 years after your last app interaction, or as required by law. Location data is retained temporarily (e.g., for session duration) and anonymized where possible.

Your Rights
Under the Data Privacy Act of 2012 (Sections 16-18) and GDPR (Chapters 3), you have rights including:

Access: Request a copy of your data.

Correction: Update inaccurate information.

Deletion: Request erasure (subject to legal exceptions).

Objection: Opt out of certain processing.

Portability: Receive your data in a transferable format.

Withdrawal of Consent: Revoke consent at any time, though this may limit app functionality.

To exercise these rights, contact us via the details above. We will respond within 30 days (extendable under GDPR). There are no age restrictions for HydroCast, but users under 18 should have parental consent for data processing.

International Data Transfers
As HydroCast is Philippines-focused, data is primarily stored and processed locally. If third-party APIs involve international transfers, we ensure compliance with DPA 2012 and GDPR safeguards (e.g., standard contractual clauses).

Children's Privacy
HydroCast does not target children under 13, but as there are no age restrictions, we advise parental supervision. We comply with relevant child data protections under DPA 2012.

Changes to This Policy
We may update this policy; significant changes will be notified via the app. Your continued use after changes indicates acceptance.''',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Helper method to show Terms and Conditions modal
  void _showTermsAndConditionsModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.8,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Terms and Conditions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      '''Terms and Conditions for HydroCast
Effective Date: September 24, 2025

Acceptance of Terms
These Terms and Conditions ("Terms") govern your use of HydroCast, a mobile application developed by students at the Polytechnic University of the Philippines (PUP) for water-level forecasting, notifications, and evacuation guidance in the Philippines. By downloading, installing, or using HydroCast, you agree to these Terms. If you do not agree, do not use the app.

HydroCast is provided "as is" as a student project and is not affiliated with PUP or any government entity. We reserve the right to modify these Terms at any time; updates will be posted in the app, and continued use constitutes acceptance.

Eligibility and Account
HydroCast is available to users in the Philippines with no age restrictions. You must provide accurate information during signup. You are responsible for maintaining the confidentiality of your account and any passwords. Notify us immediately of unauthorized access.

Use of the Service
You may use HydroCast for personal, non-commercial purposes to access water-level forecasts, receive notifications, and view evacuation guidance. You agree not to:

Modify, reverse-engineer, or distribute the app without permission.

Use the app for illegal activities or to harm others.

Interfere with app functionality or servers.

Collect data from other users without consent.

We may suspend or terminate your access for violations, without liability.

Integration with Third-Party Services
HydroCast relies on third-party APIs (e.g., Open-Meteo, PAGASA/MMDA) for data. We are not responsible for the accuracy, availability, or privacy practices of these services. Your use of integrated features is subject to their terms.

Intellectual Property
All content, code, and designs in HydroCast are owned by the developer or licensed sources. You are granted a limited, non-exclusive license to use the app for personal purposes. Do not reproduce or distribute without written permission.

Disclaimers and Limitations of Liability
HydroCast provides forecasting and guidance based on available data, but we make no warranties regarding accuracy, completeness, or timeliness. Forecasts are predictive and may be affected by unforeseen factors (e.g., weather changes, data errors).

Disclaimer for Accuracy: The information provided, including water-level forecasts, notifications, and evacuation suggestions, is for informational purposes only and should not be relied upon as professional advice. In emergencies, consult official sources like PAGASA, MMDA, or local authorities. We disclaim all liability for any damages, injuries, or losses arising from reliance on app data, including but not limited to inaccuracies in predictions or delays in notifications.

TO THE FULLEST EXTENT PERMITTED BY LAW, HYDROCAST AND ITS DEVELOPER SHALL NOT BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES, INCLUDING LOSS OF DATA, PROFITS, OR PROPERTY DAMAGE, EVEN IF ADVISED OF THE POSSIBILITY. LIABILITY IS LIMITED TO PHP 1,000 OR THE AMOUNT YOU PAID FOR THE APP (IF ANY).

These disclaimers comply with Philippine law, including limitations under the Civil Code (Republic Act No. 386).

Indemnification
You agree to indemnify and hold harmless the developer from any claims, losses, or damages arising from your misuse of HydroCast or violation of these Terms.

Governing Law
These Terms are governed by the laws of the Republic of the Philippines, without regard to conflict of laws principles. Any disputes shall be resolved in the courts of Manila. For users under GDPR jurisdiction, additional rights apply as per EU law.

Severability
If any provision of these Terms is deemed invalid, the remaining provisions remain in effect.

Contact
For questions, contact the developer at: marikina.floodwatch@gmail.com''',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final logoHeight = (MediaQuery.of(context).size.height * 0.32).clamp(120.0, 300.0) as double;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 20),
              SizedBox(
                height: logoHeight,
                child: Image.asset(
                  'assets/images/HydroCast.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome!',
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Smart Forecasts for Smarter Water Decisions.',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: () {
                  context.push('/signup');
                },
                child: const Text('Continue with Email'),
              ),
              const SizedBox(height: 16),
              // Use the loading flag for the Google button
              _isGoogleLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: () async {
                        setState(() {
                          _isGoogleLoading = true;
                        });

                        final error = await context.read<AuthService>().signInWithGoogle();
                        
                        if (!mounted) return; 

                        setState(() {
                          _isGoogleLoading = false;
                        });

                        if (error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error), backgroundColor: Colors.red),
                          );
                        }
                      },
                      child: const Text('Continue with Google'),
                    ),
              const SizedBox(height: 24),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: textTheme.bodySmall?.copyWith(color: Colors.grey),
                  children: [
                    const TextSpan(text: 'By continuing, you agree to '),
                    TextSpan(
                      text: 'Privacy Policy',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => _showPrivacyPolicyModal(context),
                    ),
                    const TextSpan(text: ' and '),
                    TextSpan(
                      text: 'Terms & Conditions',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => _showTermsAndConditionsModal(context),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 32.0),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: textTheme.bodyMedium,
                    children: [
                      const TextSpan(text: 'Have an Account? '),
                      TextSpan(
                        text: 'Log in',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            context.push('/login');
                          },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
