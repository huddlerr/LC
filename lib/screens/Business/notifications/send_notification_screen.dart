import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';
import 'package:locals_only/screens/notifications/admin_notifications.dart';

class SendNotificationScreen extends StatefulWidget {
  const SendNotificationScreen({super.key});

  @override
  State<SendNotificationScreen> createState() => _SendNotificationScreenState();
}

class _SendNotificationScreenState extends State<SendNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _userIdController = TextEditingController();
  final _topicController = TextEditingController();
  final _imageUrlController = TextEditingController();

  NotificationType _selectedType = NotificationType.offer;
  UserType _selectedUserType = UserType.customer;
  bool _sendToTopic = false;
  bool _sendToAllUsers = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _userIdController.dispose();
    _topicController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _sendNotification() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final title = _titleController.text.trim();
      final body = _bodyController.text.trim();
      final imageUrl = _imageUrlController.text.trim().isEmpty
          ? null
          : _imageUrlController.text.trim();

      bool success = false;

      if (_sendToTopic) {
        // Send to topic
        final topic = _topicController.text.trim();
        if (topic.isEmpty) {
          Get.snackbar(
            'Error',
            'Please enter a topic name',
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          return;
        }

        success = await AdminNotificationHelper.instance.sendToTopic(
          topic: topic,
          title: title,
          body: body,
          type: _selectedType,
          imageUrl: imageUrl,
        );
      } else if (_sendToAllUsers) {
        // Send to all users of selected type
        final count = await AdminNotificationHelper.instance
            .sendSystemAnnouncement(
          title: title,
          body: body,
          targetUserType: _selectedUserType,
          imageUrl: imageUrl,
        );

        success = count > 0;
        if (success) {
          Get.snackbar(
            'Success',
            'Notification sent to $count users',
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }
      } else {
        // Send to specific user
        final userId = _userIdController.text.trim();
        if (userId.isEmpty) {
          Get.snackbar(
            'Error',
            'Please enter a user ID',
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          return;
        }

        success = await AdminNotificationHelper.instance.sendToUser(
          userId: userId,
          userType: _selectedUserType,
          title: title,
          body: body,
          type: _selectedType,
          imageUrl: imageUrl,
        );
      }

      setState(() {
        _isLoading = false;
      });

      if (success) {
        Get.snackbar(
          'Success',
          'Notification sent successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
        // Clear form
        _titleController.clear();
        _bodyController.clear();
        _userIdController.clear();
        _topicController.clear();
        _imageUrlController.clear();
      } else {
        Get.snackbar(
          'Error',
          'Failed to send notification',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      Get.snackbar(
        'Error',
        'Error sending notification: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Notification'),
        backgroundColor: Appcolors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Send Mode Selection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Send To',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      RadioListTile<bool>(
                        title: const Text('Specific User'),
                        value: false,
                        groupValue: _sendToTopic && !_sendToAllUsers
                            ? null
                            : _sendToAllUsers
                                ? null
                                : false,
                        onChanged: (value) {
                          setState(() {
                            _sendToTopic = false;
                            _sendToAllUsers = false;
                          });
                        },
                      ),
                      RadioListTile<bool>(
                        title: const Text('Topic'),
                        value: true,
                        groupValue: _sendToTopic,
                        onChanged: (value) {
                          setState(() {
                            _sendToTopic = value ?? false;
                            _sendToAllUsers = false;
                          });
                        },
                      ),
                      RadioListTile<bool>(
                        title: const Text('All Users'),
                        value: true,
                        groupValue: _sendToAllUsers,
                        onChanged: (value) {
                          setState(() {
                            _sendToAllUsers = value ?? false;
                            _sendToTopic = false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // User Type Selection (if not sending to topic)
              if (!_sendToTopic)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'User Type',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        RadioListTile<UserType>(
                          title: const Text('Customer'),
                          value: UserType.customer,
                          groupValue: _selectedUserType,
                          onChanged: (value) {
                            setState(() {
                              _selectedUserType = value!;
                            });
                          },
                        ),
                        RadioListTile<UserType>(
                          title: const Text('Business'),
                          value: UserType.business,
                          groupValue: _selectedUserType,
                          onChanged: (value) {
                            setState(() {
                              _selectedUserType = value!;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Notification Type
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notification Type',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<NotificationType>(
                        value: _selectedType,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: 'Type',
                        ),
                        items: NotificationType.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(
                              type.name[0].toUpperCase() +
                                  type.name.substring(1),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedType = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // User ID or Topic
              if (!_sendToAllUsers)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: TextFormField(
                      controller: _sendToTopic
                          ? _topicController
                          : _userIdController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: _sendToTopic ? 'Topic Name' : 'User ID',
                        hintText: _sendToTopic
                            ? 'e.g., all_customers, vip_users'
                            : 'Enter user ID',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return _sendToTopic
                              ? 'Please enter a topic name'
                              : 'Please enter a user ID';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Title
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Title',
                      hintText: 'Enter notification title',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a title';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Body
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextFormField(
                    controller: _bodyController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Message',
                      hintText: 'Enter notification message',
                    ),
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a message';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Image URL (optional)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextFormField(
                    controller: _imageUrlController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Image URL (Optional)',
                      hintText: 'https://example.com/image.jpg',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Send Button
              ElevatedButton(
                onPressed: _isLoading ? null : _sendNotification,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Appcolors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Send Notification',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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

