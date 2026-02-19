import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:image_picker/image_picker.dart';
import 'package:locals_only/screens/location/location_picker_screen.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:locals_only/controllers/create_offer_controller.dart';
import 'package:locals_only/controllers/business_home_controller.dart';

class CreateOfferScreen extends StatelessWidget {
  const CreateOfferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Use pre-initialized controller for better performance
    final controller = Get.find<CreateOfferController>(tag: 'create_offer');

    return Scaffold(
      body: Stack(
        children: [
          // Purple Background - Fills entire screen
          Container(
            width: double.infinity,
            height: double.infinity,
            color: Appcolors.primary,
            child: Padding(
              padding: const EdgeInsets.only(top: 60.0, left: 20),
              child: Text(
                'Create Offer',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          // White Content Container - Positioned above purple background
          Positioned(
            top: 130, // Start below the header
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Form(
                key: controller.formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Error Message
                      Obx(() {
                        if (controller.errorMessage.isNotEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red[200]!),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red[600],
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    controller.errorMessage,
                                    style: TextStyle(
                                      color: Colors.red[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),

                      // Offer Title
                      _buildFormField(
                        label: 'Offer Title',
                        controller: controller.offerTitleController,
                        hintText: 'Enter Offer Title...',
                        validator: controller.validateOfferTitle,
                      ),

                      const SizedBox(height: 20),

                      // Description
                      _buildFormField(
                        label: 'Description',
                        controller: controller.descriptionController,
                        hintText: 'Enter Description....',
                        maxLines: 3,
                        validator: controller.validateDescription,
                      ),

                      const SizedBox(height: 20),

                      // Upload Image
                      _buildImageUploadField(controller, context),

                      const SizedBox(height: 20),

                      // Actual Price
                      _buildFormField(
                        label: 'Actual Price',
                        controller: controller.actualPriceController,
                        hintText: 'Enter Price...',
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        validator: controller.validateActualPrice,
                      ),

                      const SizedBox(height: 20),

                      // Discount Type
                      _buildDropdownField(
                        label: 'Discount Type',
                        value: controller.selectedDiscountType,
                        items: controller.discountTypes,
                        hintText: 'Choose Discount Type',
                        onChanged: (value) =>
                            controller.setSelectedDiscountType(value),
                        validator: controller.validateDiscountType,
                      ),

                      const SizedBox(height: 20),

                      // Discount Value
                      _buildFormField(
                        label: 'Discount Value',
                        controller: controller.discountValueController,
                        hintText: '20% , 50%',
                        keyboardType: TextInputType.text,
                        validator: controller.validateDiscountValue,
                      ),

                      const SizedBox(height: 20),

                      // Location
                      _buildLocationField(controller, context),

                      const SizedBox(height: 20),

                      // Date and Time Row
                      Row(
                        children: [
                          // Start Date
                          Expanded(
                            child: _buildFormField(
                              label: 'Start Date',
                              controller: controller.startDateController,
                              hintText: 'Select Date',
                              suffixIcon: Icons.calendar_today,
                              readOnly: true,
                              onTap: () => controller.selectStartDate(context),
                              validator: controller.validateStartDate,
                            ),
                          ),
                          const SizedBox(width: 16),
                          // End Date
                          Expanded(
                            child: _buildFormField(
                              label: 'End Date',
                              controller: controller.endDateController,
                              hintText: 'Select Date',
                              suffixIcon: Icons.calendar_today,
                              readOnly: true,
                              onTap: () => controller.selectEndDate(context),
                              validator: controller.validateEndDate,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Time Row
                      Row(
                        children: [
                          // Start Time
                          Expanded(
                            child: _buildFormField(
                              label: 'Start Time',
                              controller: controller.startTimeController,
                              hintText: 'Select Time',
                              suffixIcon: Icons.access_time,
                              readOnly: true,
                              onTap: () => controller.selectStartTime(context),
                              validator: controller.validateStartTime,
                            ),
                          ),
                          const SizedBox(width: 16),
                          // End Time
                          Expanded(
                            child: _buildFormField(
                              label: 'End Time',
                              controller: controller.endTimeController,
                              hintText: 'Select Time',
                              suffixIcon: Icons.access_time,
                              readOnly: true,
                              onTap: () => controller.selectEndTime(context),
                              validator: controller.validateEndTime,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),

                      // Action Buttons
                      Row(
                        children: [
                          // Publish Offer Button
                          Expanded(
                            child: Obx(
                              () => ElevatedButton(
                                onPressed: controller.isLoading
                                    ? null
                                    : _handlePublishOffer,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Appcolors.softGreen,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                child: controller.isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        'Publish Offer',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          // const SizedBox(width: 16),
                          // // Cancel Button
                          // Expanded(
                          //   child: OutlinedButton(
                          //     onPressed: () {
                          //       Navigator.of(context).pop();
                          //     },
                          //     style: OutlinedButton.styleFrom(
                          //       side: BorderSide(color: Appcolors.softGreen),
                          //       padding: const EdgeInsets.symmetric(
                          //         vertical: 16,
                          //       ),
                          //       shape: RoundedRectangleBorder(
                          //         borderRadius: BorderRadius.circular(12),
                          //       ),
                          //     ),
                          //     child: Text(
                          //       'Cancel',
                          //       style: TextStyle(
                          //         color: Appcolors.softGreen,
                          //         fontSize: 16,
                          //         fontWeight: FontWeight.bold,
                          //       ),
                          //     ),
                          //   ),
                          // ),
                        ],
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for form submission
  Future<void> _handlePublishOffer() async {
    final controller = Get.find<CreateOfferController>(tag: 'create_offer');
    final success = await controller.submitOffer();

    if (success) {
      // Clear the form fields
      controller.resetForm();

      Get.snackbar(
        'Success',
        'Offer published successfully!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );

      // Navigate to home tab (index 0) in the bottom navigation
      // Use GetX to set the current tab index
      Get.find<BusinessHomeController>().setCurrentIndex(0);
    }
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    IconData? suffixIcon,
    int maxLines = 1,
    bool readOnly = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: Colors.grey[400]),
            suffixIcon: suffixIcon != null
                ? Icon(suffixIcon, color: Colors.grey[600], size: 20)
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Appcolors.softGreen, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          maxLines: maxLines,
          readOnly: readOnly,
          keyboardType: keyboardType,
          validator: validator,
          onTap: onTap,
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required String hintText,
    required Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: Colors.grey[400]),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Appcolors.softGreen, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          items: items.map((String item) {
            return DropdownMenuItem<String>(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildImageUploadField(
    CreateOfferController controller,
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upload Image',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _showImageSourceDialog(controller, context),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Obx(
              () => Row(
                children: [
                  Expanded(
                    child: Text(
                      controller.selectedImage != null
                          ? controller.selectedImage!.path.split('/').last
                          : 'Upload Your Photo...',
                      style: TextStyle(
                        color: controller.selectedImage != null
                            ? Colors.black87
                            : Colors.grey[400],
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (controller.selectedImage != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: FileImage(controller.selectedImage!),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Icon(Icons.upload, color: Colors.grey[600], size: 20),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showImageSourceDialog(
    CreateOfferController controller,
    BuildContext context,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  controller.pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.of(context).pop();
                  controller.pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.cancel),
                title: const Text('Cancel'),
                onTap: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLocationField(
    CreateOfferController controller,
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Location',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _openLocationPicker(controller, context),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Obx(
              () => Row(
                children: [
                  Expanded(
                    child: Text(
                      controller.locationText.isNotEmpty
                          ? controller.locationText
                          : 'Enter A Location...',
                      style: TextStyle(
                        color: controller.locationText.isNotEmpty
                            ? Colors.black87
                            : Colors.grey[400],
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Icon(Icons.location_on, color: Colors.grey[600], size: 20),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openLocationPicker(
    CreateOfferController controller,
    BuildContext context,
  ) async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (context) => const LocationPickerScreen()),
    );

    if (result != null) {
      controller.setSelectedLocation(
        result['location'] as LatLng,
        result['address'] as String,
      );
    }
  }
}
