import 'package:flutter/material.dart';
import 'package:locals_only/widgets/dailog_widget.dart';

class DialogExample extends StatefulWidget {
  const DialogExample({super.key});

  @override
  State<DialogExample> createState() => _DialogExampleState();
}

class _DialogExampleState extends State<DialogExample> {
  String? selectedIdFile;
  String? selectedDocumentFile;

  void _showVerificationDialog() {
    showCustomDialog(
      context: context,
      title: "Verify Your Identity & Address",
      data: [
        UploadField(
          label: "Upload ID",
          placeholder:
              "Eg. Driver's Licence, Utility Bill, Student/Military/Work ID...",
          selectedFile: selectedIdFile,
          onUpload: () {
            // Handle ID upload
            setState(() {
              selectedIdFile = "Driver's License selected";
            });
          },
        ),
        UploadField(
          label: "Upload Document",
          placeholder: "Upload Official Document To Proof Residency",
          selectedFile: selectedDocumentFile,
          onUpload: () {
            // Handle document upload
            setState(() {
              selectedDocumentFile = "Utility Bill selected";
            });
          },
        ),
      ],
      buttons: [
        DialogButton(
          text: "Verify",
          onPressed: () {
            Navigator.of(context).pop();
            // Handle verification
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Verification submitted!")),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Dialog Example")),
      body: Center(
        child: ElevatedButton(
          onPressed: _showVerificationDialog,
          child: const Text("Show Verification Dialog"),
        ),
      ),
    );
  }
}
