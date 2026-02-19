import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:io';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // App version from pubspec.yaml (version: 1.0.0+1)
    const appVersion = '1.0.0';
    const buildNumber = '1';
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
                    'About Locals Only',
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
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),

                    // App Logo/Icon
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB100B1).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFFB100B1).withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.location_on,
                        size: 50,
                        color: Color(0xFFB100B1),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // App Name
                    const Text(
                      'Locals Only',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // App Version
                    Text(
                      'Version $appVersion (Build $buildNumber)',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Description Section
                    _buildSection(
                      title: 'About',
                      child: const Text(
                        'Locals Only is a community-driven platform that connects local businesses with customers in their neighborhood. Discover exclusive offers, support local businesses, and enjoy personalized deals tailored to your location.',
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Features Section
                    _buildSection(
                      title: 'Features',
                      child: Column(
                        children: [
                          _buildFeatureItem(
                            icon: Icons.location_on,
                            title: 'Location-Based Offers',
                            description:
                                'Find offers and deals near you based on your location',
                          ),
                          const SizedBox(height: 16),
                          _buildFeatureItem(
                            icon: Icons.qr_code,
                            title: 'QR Code Redemption',
                            description:
                                'Easily redeem offers using QR codes at local businesses',
                          ),
                          const SizedBox(height: 16),
                          _buildFeatureItem(
                            icon: Icons.star,
                            title: 'Reviews & Ratings',
                            description:
                                'Share your experiences and help others discover great places',
                          ),
                          const SizedBox(height: 16),
                          _buildFeatureItem(
                            icon: Icons.notifications,
                            title: 'Personalized Notifications',
                            description:
                                'Get notified about new offers and updates from your favorite businesses',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Contact Section
                    _buildSection(
                      title: 'Contact Us',
                      child: Column(
                        children: [
                          _buildContactItem(
                            icon: Icons.email_outlined,
                            title: 'Email',
                            value: 'support@localsonly.com',
                            onTap: () {
                              // TODO: Open email app
                              Get.snackbar(
                                'Email',
                                'support@localsonly.com',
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
                              // TODO: Open phone dialer
                              Get.snackbar(
                                'Phone',
                                '+1 (555) 123-4567',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: const Color(0xFFB100B1),
                                colorText: Colors.white,
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          _buildContactItem(
                            icon: Icons.language_outlined,
                            title: 'Website',
                            value: 'www.localsonly.com',
                            onTap: () {
                              // TODO: Open website
                              Get.snackbar(
                                'Website',
                                'www.localsonly.com',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: const Color(0xFFB100B1),
                                colorText: Colors.white,
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Copyright Info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey[200]!,
                        ),
                      ),
                      child: Text(
                        '© ${DateTime.now().year} Locals Only. All rights reserved.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Platform Info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey[200]!,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Platform.isIOS
                                ? Icons.phone_iphone
                                : Platform.isAndroid
                                    ? Icons.phone_android
                                    : Icons.computer,
                            size: 20,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Platform.isIOS
                                ? 'iOS'
                                : Platform.isAndroid
                                    ? 'Android'
                                    : 'Platform',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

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

  Widget _buildSection({
    required String title,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFB100B1).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 24,
            color: const Color(0xFFB100B1),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey[200]!,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFB100B1).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 20,
                color: const Color(0xFFB100B1),
              ),
            ),
            const SizedBox(width: 16),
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
                  const SizedBox(height: 4),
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
            Icon(
              Icons.chevron_right,
              color: Colors.grey[400],
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

