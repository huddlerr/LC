import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:locals_only/consts/colors.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  final String _phoneNumber = '(773) 463-9999';
  final String _email = 'example@gmail.com';
  final String _instagramHandle = 'Locals Only';
  final String _facebookHandle = 'Locals Only';
  final String _youtubeHandle = 'Locals Only';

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
                    'Contact Us',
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
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Introduction Text
                    Text(
                      'You can get touch with us through below platforms. our team will reach out to you as soon as possible',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Customer Support Section
                    _buildCustomerSupportCard(),

                    const SizedBox(height: 20),

                    // Social Media Section
                    _buildSocialMediaCard(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerSupportCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customer Support',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),

          // Phone Number
          _buildContactItem(
            icon: Icons.phone,
            title: 'Contact Number',
            subtitle: _phoneNumber,
            onTap: () => _makePhoneCall(),
          ),

          const SizedBox(height: 20),

          // Email
          _buildContactItem(
            icon: Icons.email,
            title: 'Email Address',
            subtitle: _email,
            onTap: () => _sendEmail(),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialMediaCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Social media',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),

          // Instagram
          _buildSocialMediaItem(
            icon: Icons.camera_alt,
            title: 'Instagram',
            subtitle: _instagramHandle,
            iconColor: Colors.purple,
            onTap: () => _openInstagram(),
          ),

          const SizedBox(height: 16),

          // Facebook
          _buildSocialMediaItem(
            icon: Icons.facebook,
            title: 'Facebook',
            subtitle: _facebookHandle,
            iconColor: Colors.blue[700]!,
            onTap: () => _openFacebook(),
          ),

          const SizedBox(height: 16),

          // YouTube
          _buildSocialMediaItem(
            icon: Icons.play_circle_filled,
            title: 'YouTube',
            subtitle: _youtubeHandle,
            iconColor: Colors.red[600]!,
            onTap: () => _openYouTube(),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.grey[600], size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialMediaItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 16),
          ],
        ),
      ),
    );
  }

  // URL Launcher Methods
  Future<void> _makePhoneCall() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: _phoneNumber);
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        _showErrorSnackbar('Could not make phone call');
      }
    } catch (e) {
      _showErrorSnackbar('Error making phone call: $e');
    }
  }

  Future<void> _sendEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: _email,
      query: 'subject=Contact Us - Support Request',
    );
    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        _showErrorSnackbar('Could not open email app');
      }
    } catch (e) {
      _showErrorSnackbar('Error opening email: $e');
    }
  }

  Future<void> _openInstagram() async {
    // Try to open Instagram app first
    final Uri instagramAppUri = Uri.parse(
      'instagram://user?username=localsonly',
    );
    final Uri instagramWebUri = Uri.parse(
      'https://www.instagram.com/localsonly',
    );

    try {
      if (await canLaunchUrl(instagramAppUri)) {
        await launchUrl(instagramAppUri);
      } else if (await canLaunchUrl(instagramWebUri)) {
        await launchUrl(instagramWebUri);
      } else {
        _showErrorSnackbar('Could not open Instagram');
      }
    } catch (e) {
      _showErrorSnackbar('Error opening Instagram: $e');
    }
  }

  Future<void> _openFacebook() async {
    // Try to open Facebook app first
    final Uri facebookAppUri = Uri.parse('fb://page/localsonly');
    final Uri facebookWebUri = Uri.parse('https://www.facebook.com/localsonly');

    try {
      if (await canLaunchUrl(facebookAppUri)) {
        await launchUrl(facebookAppUri);
      } else if (await canLaunchUrl(facebookWebUri)) {
        await launchUrl(facebookWebUri);
      } else {
        _showErrorSnackbar('Could not open Facebook');
      }
    } catch (e) {
      _showErrorSnackbar('Error opening Facebook: $e');
    }
  }

  Future<void> _openYouTube() async {
    // Try to open YouTube app first
    final Uri youtubeAppUri = Uri.parse('vnd.youtube://channel/localsonly');
    final Uri youtubeWebUri = Uri.parse('https://www.youtube.com/@localsonly');

    try {
      if (await canLaunchUrl(youtubeAppUri)) {
        await launchUrl(youtubeAppUri);
      } else if (await canLaunchUrl(youtubeWebUri)) {
        await launchUrl(youtubeWebUri);
      } else {
        _showErrorSnackbar('Could not open YouTube');
      }
    } catch (e) {
      _showErrorSnackbar('Error opening YouTube: $e');
    }
  }

  void _showErrorSnackbar(String message) {
    Get.snackbar(
      'Error',
      message,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
    );
  }
}
