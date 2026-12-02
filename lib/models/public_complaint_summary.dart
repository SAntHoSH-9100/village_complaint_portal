class PublicComplaintSummary {
  final String publicId;
  final String publicReference;
  final String department;
  final String priority;
  final String status;
  final String summary;
  final DateTime publishedAt;

  PublicComplaintSummary({
    required this.publicId,
    required this.publicReference,
    required this.department,
    required this.priority,
    required this.status,
    required this.summary,
    required this.publishedAt,
  });

  factory PublicComplaintSummary.fromJson(Map<String, dynamic> json) {
    final pubId = json['public_id']?.toString() ?? '';
    final pubRef = json['public_reference']?.toString();
    final reference = (pubRef != null && pubRef.isNotEmpty) ? pubRef : pubId;

    return PublicComplaintSummary(
      publicId: pubId,
      publicReference: reference,
      department: json['department']?.toString() ?? 'General Administration',
      priority: json['priority']?.toString() ?? 'Medium',
      status: json['status']?.toString() ?? 'Published',
      summary: json['summary']?.toString() ?? '',
      publishedAt:
          DateTime.tryParse(json['published_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
