import 'package:flutter/material.dart';
import 'package:locals_only/consts/colors.dart';

class CustomDialog extends StatelessWidget {
  final String title;
  final List<Widget> data;
  final List<DialogButton> buttons;
  final VoidCallback? onClose;

  const CustomDialog({
    super.key,
    required this.title,
    required this.data,
    required this.buttons,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with title and close button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (onClose != null)
                    GestureDetector(
                      onTap: onClose,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Appcolors.softGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Data content in column
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: data,
              ),
            ),

            // Buttons section
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                children: buttons.map((button) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(width: double.infinity, child: button),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DialogButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? textColor;
  final bool isPrimary;

  const DialogButton({
    super.key,
    required this.text,
    this.onPressed,
    this.backgroundColor,
    this.textColor,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor:
            backgroundColor ??
            (isPrimary ? Appcolors.softGreen : Colors.grey[300]),
        foregroundColor:
            textColor ?? (isPrimary ? Colors.white : Colors.black87),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: isPrimary ? FontWeight.bold : FontWeight.w500,
        ),
      ),
    );
  }
}

class UploadField extends StatelessWidget {
  final String label;
  final String placeholder;
  final VoidCallback? onUpload;
  final String? selectedFile;
  final bool isRequired;
  final String? errorText;
  final bool showError;

  const UploadField({
    super.key,
    required this.label,
    required this.placeholder,
    this.onUpload,
    this.selectedFile,
    this.isRequired = false,
    this.errorText,
    this.showError = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasFile = selectedFile != null && selectedFile!.isNotEmpty;
    final bool isError = showError && isRequired && !hasFile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onUpload,
          child: Container(
            decoration: BoxDecoration(
              color: hasFile ? Colors.green[50] : Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isError
                    ? Colors.red
                    : hasFile
                    ? Colors.green
                    : Colors.grey[300]!,
                width: isError ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        if (hasFile)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            child: Icon(
                              Icons.check_circle,
                              color: Colors.green[600],
                              size: 16,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            selectedFile ?? placeholder,
                            style: TextStyle(
                              color: selectedFile != null
                                  ? Colors.black87
                                  : Colors.grey[600],
                              fontSize: 12,
                              fontWeight: hasFile
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isError
                        ? Colors.red
                        : hasFile
                        ? Colors.green
                        : Colors.grey[600],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isError
                        ? Icons.error
                        : hasFile
                        ? Icons.check
                        : Icons.upload,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isError) ...[
          const SizedBox(height: 4),
          Text(
            errorText ?? 'This field is required',
            style: const TextStyle(
              color: Colors.red,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

// Validation helper for upload fields
class UploadValidation {
  static bool validateUploadFields(List<UploadField> fields) {
    for (var field in fields) {
      if (field.isRequired &&
          (field.selectedFile == null || field.selectedFile!.isEmpty)) {
        return false;
      }
    }
    return true;
  }

  static List<String> getValidationErrors(List<UploadField> fields) {
    List<String> errors = [];
    for (var field in fields) {
      if (field.isRequired &&
          (field.selectedFile == null || field.selectedFile!.isEmpty)) {
        errors.add('${field.label} is required');
      }
    }
    return errors;
  }
}

// Helper function to show the dialog
void showCustomDialog({
  required BuildContext context,
  required String title,
  required List<Widget> data,
  required List<DialogButton> buttons,
  VoidCallback? onClose,
}) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) {
      return CustomDialog(
        title: title,
        data: data,
        buttons: buttons,
        onClose: onClose ?? () => Navigator.of(context).pop(),
      );
    },
  );
}
