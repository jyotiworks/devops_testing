import 'package:flutter/material.dart';

import '../../domain/entities/auth_models.dart';

class DocumentUploadCard extends StatelessWidget {
  const DocumentUploadCard({
    super.key,
    required this.documentType,
    required this.document,
    required this.onUpload,
  });

  final DriverDocumentType documentType;
  final DriverDocument? document;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final uploaded = document != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                uploaded ? Icons.check_circle : Icons.upload_file_outlined,
                color: uploaded ? const Color(0xFF0F766E) : const Color(0xFF475569),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  documentType.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Chip(label: Text(uploaded ? 'Uploaded' : 'Pending')),
            ],
          ),
          const SizedBox(height: 8),
          Text(documentType.helper),
          const SizedBox(height: 12),
          Text(
            uploaded
                ? 'Attached file: ${document!.fileName}'
                : 'Attach a clear file or sample filename.',
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onUpload,
            child: Text(uploaded ? 'Replace file' : 'Select file'),
          ),
        ],
      ),
    );
  }
}
