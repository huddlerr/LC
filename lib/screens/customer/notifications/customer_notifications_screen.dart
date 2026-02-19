import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:timeago/timeago.dart' as timeago;

class CustomerNotificationsScreen extends StatefulWidget {
  const CustomerNotificationsScreen({super.key});

  @override
  State<CustomerNotificationsScreen> createState() =>
      _CustomerNotificationsScreenState();
}

class _CustomerNotificationsScreenState
    extends State<CustomerNotificationsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    // Get current user ID from your auth service
    // Example: _currentUserId = AuthService.instance.currentUser?.uid;
    // For now, using a placeholder
    setState(() {
      _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    });
  }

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
                    'Notifications',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  // Mark all as read button
                  TextButton(
                    onPressed: _markAllAsRead,
                    child: const Text(
                      'Mark all read',
                      style: TextStyle(color: Colors.white, fontSize: 14),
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
              child: _currentUserId == null
                  ? const Center(child: CircularProgressIndicator())
                  : _buildNotificationsList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('notifications')
          .where('userId', isEqualTo: _currentUserId)
          .where('userType', isEqualTo: UserType.customer.name)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Appcolors.primary),
            ),
          );
        }

        final notifications = snapshot.data?.docs ?? [];

        if (notifications.isEmpty) {
          return _buildEmptyState();
        }

        return ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
          child: ListView.separated(
            padding: const EdgeInsets.all(0),
            itemCount: notifications.length,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: Colors.grey.withOpacity(0.2),
              indent: 20,
              endIndent: 20,
            ),
            itemBuilder: (context, index) {
              final notificationDoc = notifications[index];
              final notificationData =
                  notificationDoc.data() as Map<String, dynamic>;
              return _buildNotificationItem(
                notificationDoc.id,
                notificationData,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildNotificationItem(
    String notificationId,
    Map<String, dynamic> data,
  ) {
    final title = data['title'] as String? ?? 'Notification';
    final body = data['body'] as String? ?? '';
    final isRead = data['isRead'] as bool? ?? false;
    final type = data['type'] as String? ?? 'general';
    final createdAt = data['createdAt'] as Timestamp?;
    final imageUrl = data['imageUrl'] as String?;

    // Get icon based on notification type
    final icon = _getIconForType(type);

    // Format time
    String timeAgo = 'Just now';
    if (createdAt != null) {
      final dateTime = createdAt.toDate();
      timeAgo = timeago.format(dateTime);
    }

    return InkWell(
      onTap: () => _handleNotificationTap(notificationId, data),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        color: isRead ? Colors.white : Colors.purple[50],
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon or Image
            if (imageUrl != null && imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildIconContainer(icon, isRead);
                  },
                ),
              )
            else
              _buildIconContainer(icon, isRead),

            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isRead ? FontWeight.normal : FontWeight.w600,
                      color: isRead ? Colors.grey[600] : Colors.black87,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 12,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        timeAgo,
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getTypeColor(type).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _getTypeLabel(type),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _getTypeColor(type),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Unread indicator & Actions
            Column(
              children: [
                if (!isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Appcolors.teal,
                      shape: BoxShape.circle,
                    ),
                  ),
                const SizedBox(height: 8),
                PopupMenuButton(
                  icon: Icon(
                    Icons.more_vert,
                    size: 18,
                    color: Colors.grey[600],
                  ),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'markRead',
                      child: Row(
                        children: [
                          Icon(
                            isRead
                                ? Icons.mark_email_unread
                                : Icons.mark_email_read,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(isRead ? 'Mark as unread' : 'Mark as read'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: const [
                          Icon(Icons.delete, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'markRead') {
                      _toggleReadStatus(notificationId, !isRead);
                    } else if (value == 'delete') {
                      _deleteNotification(notificationId);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconContainer(IconData icon, bool isRead) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: isRead
            ? Colors.grey[100]
            : Appcolors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        color: isRead ? Colors.grey[600] : Appcolors.primary,
        size: 24,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 20),
          Text(
            'No Notifications',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ll see notifications here when you have them.',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
          const SizedBox(height: 20),
          Text(
            'Error Loading Notifications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              error,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => setState(() {}),
            style: ElevatedButton.styleFrom(
              backgroundColor: Appcolors.primary,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'offer':
        return Icons.local_offer;
      case 'redemption':
        return Icons.check_circle;
      case 'review':
        return Icons.star;
      case 'accountUpdate':
        return Icons.person;
      case 'systemAnnouncement':
        return Icons.campaign;
      case 'alert':
        return Icons.warning;
      case 'admin':
        return Icons.admin_panel_settings;
      default:
        return Icons.notifications;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'offer':
        return Colors.orange;
      case 'redemption':
        return Colors.green;
      case 'review':
        return Colors.amber;
      case 'accountUpdate':
        return Colors.blue;
      case 'systemAnnouncement':
        return Colors.purple;
      case 'alert':
        return Colors.red;
      case 'admin':
        return Colors.deepPurple;
      default:
        return Colors.grey;
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'offer':
        return 'OFFER';
      case 'redemption':
        return 'REDEEMED';
      case 'review':
        return 'REVIEW';
      case 'accountUpdate':
        return 'ACCOUNT';
      case 'systemAnnouncement':
        return 'ANNOUNCEMENT';
      case 'alert':
        return 'ALERT';
      case 'admin':
        return 'ADMIN';
      default:
        return 'INFO';
    }
  }

  Future<void> _handleNotificationTap(
    String notificationId,
    Map<String, dynamic> data,
  ) async {
    // Mark as read
    await _toggleReadStatus(notificationId, true);

    // Navigate based on data
    final route = data['data']?['route'] as String?;
    final type = data['type'] as String?;

    if (route != null && route.isNotEmpty) {
      Get.toNamed(route, arguments: data['data']);
    } else {
      // Handle based on type
      switch (type) {
        case 'offer':
          Get.toNamed('/customer/offer-details', arguments: data['data']);
          break;
        case 'redemption':
          Get.toNamed('/customer/redemption-success', arguments: data['data']);
          break;
        case 'review':
          Get.toNamed('/customer/write-review', arguments: data['data']);
          break;
        case 'accountUpdate':
          Get.toNamed('/customer/profile');
          break;
        default:
          // Stay on notifications screen
          break;
      }
    }
  }

  Future<void> _toggleReadStatus(String notificationId, bool isRead) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': isRead,
        'readAt': isRead ? FieldValue.serverTimestamp() : null,
      });
    } catch (e) {
      debugPrint('Error toggling read status: $e');
      Get.snackbar(
        'Error',
        'Failed to update notification',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[400],
        colorText: Colors.white,
      );
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();

      Get.snackbar(
        'Deleted',
        'Notification deleted',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      debugPrint('Error deleting notification: $e');
      Get.snackbar(
        'Error',
        'Failed to delete notification',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[400],
        colorText: Colors.white,
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final batch = _firestore.batch();

      final notifications = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: _currentUserId)
          .where('userType', isEqualTo: UserType.customer.name)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in notifications.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      Get.snackbar(
        'Success',
        'All notifications marked as read',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      debugPrint('Error marking all as read: $e');
      Get.snackbar(
        'Error',
        'Failed to mark all as read',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[400],
        colorText: Colors.white,
      );
    }
  }
}
