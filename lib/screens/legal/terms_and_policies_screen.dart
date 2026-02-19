import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';

class TermsAndPoliciesScreen extends StatefulWidget {
  const TermsAndPoliciesScreen({super.key});

  @override
  State<TermsAndPoliciesScreen> createState() => _TermsAndPoliciesScreenState();
}

class _TermsAndPoliciesScreenState extends State<TermsAndPoliciesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.primary,
      body: Column(
        children: [
          // Header
          SafeArea(
            child: Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const Text(
                    'Terms & Policies',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  // Tab Bar
                  Container(
                    margin: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: Appcolors.softGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey[600],
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      tabs: const [
                        Tab(text: 'Terms'),
                        Tab(text: 'Privacy'),
                        Tab(text: 'Cookies'),
                        Tab(text: 'Support'),
                      ],
                    ),
                  ),

                  // Tab Content
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildTermsOfService(),
                        _buildPrivacyPolicy(),
                        _buildCookiePolicy(),
                        _buildSupportPolicy(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsOfService() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Terms of Service'),
          const SizedBox(height: 16),
          _buildLastUpdated('Last updated: January 1, 2024'),
          const SizedBox(height: 24),

          _buildSubsection(
            title: '1. Acceptance of Terms',
            content:
                'By accessing and using Locals Only, you accept and agree to be bound by the terms and provision of this agreement. If you do not agree to abide by the above, please do not use this service.',
          ),

          _buildSubsection(
            title: '2. Use License',
            content:
                'Permission is granted to temporarily download one copy of Locals Only per device for personal, non-commercial transitory viewing only. This is the grant of a license, not a transfer of title, and under this license you may not:\n\n• Modify or copy the materials\n• Use the materials for any commercial purpose or for any public display\n• Attempt to reverse engineer any software contained in the app\n• Remove any copyright or other proprietary notations from the materials',
          ),

          _buildSubsection(
            title: '3. User Accounts',
            content:
                'When you create an account with us, you must provide information that is accurate, complete, and current at all times. You are responsible for safeguarding the password and for all activities that occur under your account.',
          ),

          _buildSubsection(
            title: '4. Prohibited Uses',
            content:
                'You may not use our service:\n\n• For any unlawful purpose or to solicit others to perform unlawful acts\n• To violate any international, federal, provincial, or state regulations, rules, laws, or local ordinances\n• To infringe upon or violate our intellectual property rights or the intellectual property rights of others\n• To harass, abuse, insult, harm, defame, slander, disparage, intimidate, or discriminate\n• To submit false or misleading information',
          ),

          _buildSubsection(
            title: '5. Content',
            content:
                'Our service allows you to post, link, store, share and otherwise make available certain information, text, graphics, videos, or other material. You are responsible for the content that you post to the service, including its legality, reliability, and appropriateness.',
          ),

          _buildSubsection(
            title: '6. Termination',
            content:
                'We may terminate or suspend your account and bar access to the service immediately, without prior notice or liability, under our sole discretion, for any reason whatsoever, including without limitation if you breach the Terms.',
          ),

          _buildSubsection(
            title: '7. Disclaimer',
            content:
                'The information on this service is provided on an "as is" basis. To the fullest extent permitted by law, this Company excludes all representations, warranties, conditions and terms relating to our service and the use of this service.',
          ),

          _buildSubsection(
            title: '8. Governing Law',
            content:
                'These Terms shall be interpreted and governed by the laws of the United States, without regard to its conflict of law provisions.',
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPrivacyPolicy() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Privacy Policy'),
          const SizedBox(height: 16),
          _buildLastUpdated('Last updated: January 1, 2024'),
          const SizedBox(height: 24),

          _buildSubsection(
            title: 'Information We Collect',
            content:
                'We collect information you provide directly to us, such as when you create an account, use our services, or contact us for support. This may include:\n\n• Name and contact information\n• Business information and location data\n• Payment information\n• Communications with us\n• Content you post or share',
          ),

          _buildSubsection(
            title: 'How We Use Your Information',
            content:
                'We use the information we collect to:\n\n• Provide, maintain, and improve our services\n• Process transactions and send related information\n• Send technical notices, updates, security alerts, and support messages\n• Respond to your comments, questions, and requests\n• Monitor and analyze trends, usage, and activities',
          ),

          _buildSubsection(
            title: 'Information Sharing',
            content:
                'We do not sell, trade, or otherwise transfer your personal information to third parties without your consent, except:\n\n• With your explicit consent\n• To comply with legal obligations\n• To protect our rights and safety\n• In connection with a business transfer',
          ),

          _buildSubsection(
            title: 'Data Security',
            content:
                'We implement appropriate security measures to protect your personal information against unauthorized access, alteration, disclosure, or destruction. However, no method of transmission over the internet is 100% secure.',
          ),

          _buildSubsection(
            title: 'Your Rights',
            content:
                'You have the right to:\n\n• Access your personal information\n• Correct inaccurate data\n• Delete your account and data\n• Object to processing\n• Data portability\n• Withdraw consent',
          ),

          _buildSubsection(
            title: 'Cookies and Tracking',
            content:
                'We use cookies and similar tracking technologies to collect and use personal information about you. You can control cookies through your browser settings.',
          ),

          _buildSubsection(
            title: 'Children\'s Privacy',
            content:
                'Our service is not intended for children under 13. We do not knowingly collect personal information from children under 13.',
          ),

          _buildSubsection(
            title: 'Changes to This Policy',
            content:
                'We may update this privacy policy from time to time. We will notify you of any changes by posting the new policy on this page and updating the "Last updated" date.',
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildCookiePolicy() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Cookie Policy'),
          const SizedBox(height: 16),
          _buildLastUpdated('Last updated: January 1, 2024'),
          const SizedBox(height: 24),

          _buildSubsection(
            title: 'What Are Cookies',
            content:
                'Cookies are small text files that are placed on your device when you visit our website or use our app. They help us provide you with a better experience by remembering your preferences and understanding how you use our service.',
          ),

          _buildSubsection(
            title: 'Types of Cookies We Use',
            content:
                'We use several types of cookies:\n\n• Essential Cookies: Necessary for the website to function properly\n• Performance Cookies: Help us understand how visitors interact with our website\n• Functionality Cookies: Remember your preferences and settings\n• Marketing Cookies: Used to deliver relevant advertisements',
          ),

          _buildSubsection(
            title: 'How We Use Cookies',
            content:
                'We use cookies to:\n\n• Remember your login information\n• Keep track of your preferences\n• Analyze how you use our service\n• Improve our website and app performance\n• Provide personalized content and advertisements',
          ),

          _buildSubsection(
            title: 'Managing Cookies',
            content:
                'You can control and manage cookies in several ways:\n\n• Browser Settings: Most browsers allow you to refuse cookies or delete them\n• Mobile Settings: You can manage app permissions in your device settings\n• Opt-out Tools: Use industry opt-out tools for advertising cookies',
          ),

          _buildSubsection(
            title: 'Third-Party Cookies',
            content:
                'We may use third-party services that set their own cookies, including:\n\n• Google Analytics for website analytics\n• Social media platforms for sharing features\n• Advertising networks for targeted ads\n• Payment processors for transaction security',
          ),

          _buildSubsection(
            title: 'Cookie Consent',
            content:
                'By using our service, you consent to our use of cookies as described in this policy. You can withdraw your consent at any time by adjusting your browser or device settings.',
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSupportPolicy() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Support Policy'),
          const SizedBox(height: 16),
          _buildLastUpdated('Last updated: January 1, 2024'),
          const SizedBox(height: 24),

          _buildSubsection(
            title: 'Support Channels',
            content:
                'We provide support through multiple channels:\n\n• In-app support chat\n• Email support at support@localsonly.com\n• Phone support: 1-800-LOCALS-1\n• Help center and FAQ\n• Community forums',
          ),

          _buildSubsection(
            title: 'Response Times',
            content:
                'Our support team aims to respond to inquiries within:\n\n• Critical issues: 2 hours\n• General support: 24 hours\n• Feature requests: 3-5 business days\n• Bug reports: 1-2 business days',
          ),

          _buildSubsection(
            title: 'Support Hours',
            content:
                'Our support team is available:\n\n• Monday - Friday: 9:00 AM - 6:00 PM EST\n• Saturday: 10:00 AM - 4:00 PM EST\n• Sunday: Closed\n• Emergency support: 24/7 for critical issues',
          ),

          _buildSubsection(
            title: 'What We Support',
            content:
                'We provide support for:\n\n• Account and profile issues\n• Technical problems with the app\n• Payment and billing questions\n• Business listing management\n• General usage questions\n• Feature requests and feedback',
          ),

          _buildSubsection(
            title: 'What We Don\'t Support',
            content:
                'We cannot provide support for:\n\n• Third-party integrations not developed by us\n• Issues caused by device or network problems\n• Requests for custom development\n• Legal or tax advice\n• Business strategy consulting',
          ),

          _buildSubsection(
            title: 'Escalation Process',
            content:
                'If you\'re not satisfied with the initial support response:\n\n• Request escalation to a supervisor\n• Contact our customer success team\n• Submit feedback through our feedback form\n• Reach out to our executive team for critical issues',
          ),

          _buildSubsection(
            title: 'Feedback and Suggestions',
            content:
                'We welcome your feedback and suggestions for improving our service. Please submit them through:\n\n• In-app feedback form\n• Email to feedback@localsonly.com\n• Community forums\n• Social media channels',
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildLastUpdated(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Appcolors.softGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Appcolors.softGreen.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Appcolors.softGreen,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildSubsection({required String title, required String content}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
