import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TermsPoliciesScreen extends StatelessWidget {
  const TermsPoliciesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB100B1),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Terms of Service Section
                    _buildPolicySection(
                      title: 'Terms of Service',
                      lastUpdated: 'Last Updated: January 2025',
                      content: [
                        _buildSubsection(
                          title: '1. Acceptance of Terms',
                          content:
                              'By accessing and using Locals Only, you accept and agree to be bound by the terms and provision of this agreement. If you do not agree to abide by the above, please do not use this service.',
                        ),
                        _buildSubsection(
                          title: '2. User Accounts',
                          content:
                              'You are responsible for maintaining the confidentiality of your account credentials. You agree to notify us immediately of any unauthorized use of your account. We reserve the right to suspend or terminate accounts that violate these terms.',
                        ),
                        _buildSubsection(
                          title: '3. User Conduct',
                          content:
                              'You agree not to use the service to:\n• Post false or misleading information\n• Violate any laws or regulations\n• Infringe on intellectual property rights\n• Harass, abuse, or harm other users\n• Spam or send unsolicited communications',
                        ),
                        _buildSubsection(
                          title: '4. Location Services',
                          content:
                              'The app uses location services to provide location-based offers. You consent to the collection and use of your location data. You can disable location services in your device settings, but this may limit app functionality.',
                        ),
                        _buildSubsection(
                          title: '5. Offers and Redemptions',
                          content:
                              'Offers are provided by businesses and may be subject to their terms and conditions. We are not responsible for the validity, quality, or availability of offers. Redemptions are subject to business verification and availability.',
                        ),
                        _buildSubsection(
                          title: '6. Limitation of Liability',
                          content:
                              'Locals Only is provided "as is" without warranties. We are not liable for any damages arising from your use of the service, including but not limited to direct, indirect, incidental, or consequential damages.',
                        ),
                        _buildSubsection(
                          title: '7. Changes to Terms',
                          content:
                              'We reserve the right to modify these terms at any time. Continued use of the service after changes constitutes acceptance of the new terms. We will notify users of significant changes.',
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Privacy Policy Section
                    _buildPolicySection(
                      title: 'Privacy Policy',
                      lastUpdated: 'Last Updated: January 2025',
                      content: [
                        _buildSubsection(
                          title: '1. Information We Collect',
                          content:
                              'We collect information you provide directly, including:\n• Name, email, and phone number\n• Location data\n• Profile information\n• Payment information (if applicable)\n• Usage data and preferences',
                        ),
                        _buildSubsection(
                          title: '2. How We Use Your Information',
                          content:
                              'We use collected information to:\n• Provide and improve our services\n• Personalize your experience\n• Send notifications about offers\n• Process transactions\n• Communicate with you\n• Comply with legal obligations',
                        ),
                        _buildSubsection(
                          title: '3. Information Sharing',
                          content:
                              'We may share your information with:\n• Business partners for offer fulfillment\n• Service providers who assist in operations\n• Legal authorities when required by law\n• We do not sell your personal information',
                        ),
                        _buildSubsection(
                          title: '4. Data Security',
                          content:
                              'We implement appropriate security measures to protect your information. However, no method of transmission over the internet is 100% secure. You use the service at your own risk.',
                        ),
                        _buildSubsection(
                          title: '5. Your Rights',
                          content:
                              'You have the right to:\n• Access your personal information\n• Correct inaccurate data\n• Request deletion of your account\n• Opt-out of marketing communications\n• Manage privacy settings in the app',
                        ),
                        _buildSubsection(
                          title: '6. Cookies and Tracking',
                          content:
                              'We use cookies and similar technologies to improve your experience, analyze usage, and personalize content. You can control cookie preferences through your device settings.',
                        ),
                        _buildSubsection(
                          title: '7. Children\'s Privacy',
                          content:
                              'Our service is not intended for users under 13 years of age. We do not knowingly collect information from children. If we become aware of such collection, we will delete the information promptly.',
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Cookie Policy Section
                    _buildPolicySection(
                      title: 'Cookie Policy',
                      lastUpdated: 'Last Updated: January 2025',
                      content: [
                        _buildSubsection(
                          title: 'What Are Cookies',
                          content:
                              'Cookies are small text files stored on your device that help us provide and improve our services. They enable features like remembering your preferences and analyzing usage patterns.',
                        ),
                        _buildSubsection(
                          title: 'Types of Cookies We Use',
                          content:
                              '• Essential Cookies: Required for basic functionality\n• Analytics Cookies: Help us understand how users interact with the app\n• Preference Cookies: Remember your settings and preferences\n• Marketing Cookies: Used to deliver relevant advertisements',
                        ),
                        _buildSubsection(
                          title: 'Managing Cookies',
                          content:
                              'You can control cookies through your device settings. However, disabling certain cookies may affect app functionality. Most browsers allow you to refuse or delete cookies.',
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Contact Section
                    _buildContactSection(),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPolicySection({
    required String title,
    required String lastUpdated,
    required List<Widget> content,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFFB100B1),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          lastUpdated,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 20),
        ...content,
      ],
    );
  }

  Widget _buildSubsection({required String title, required String content}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(fontSize: 15, height: 1.6, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFB100B1).withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFB100B1).withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: const Color(0xFFB100B1),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Text(
                'Questions?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'If you have any questions about these Terms & Policies, please contact us:',
            style: TextStyle(fontSize: 15, height: 1.6, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          _buildContactItem(
            icon: Icons.email_outlined,
            title: 'Email',
            value: 'legal@localsonly.com',
            onTap: () {
              Get.snackbar(
                'Email',
                'legal@localsonly.com',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: const Color(0xFFB100B1),
                colorText: Colors.white,
              );
            },
          ),
          const SizedBox(height: 12),
          _buildContactItem(
            icon: Icons.phone_outlined,
            title: 'Phone',
            value: '+1 (555) 123-4567',
            onTap: () {
              Get.snackbar(
                'Phone',
                '+1 (555) 123-4567',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: const Color(0xFFB100B1),
                colorText: Colors.white,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFFB100B1)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
