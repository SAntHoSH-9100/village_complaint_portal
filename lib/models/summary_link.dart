class SummaryLink {
  final String complaintId;
  final String publicId;
  final String publicReference;
  final String department;
  final String priority;
  final String status;
  final String summary;

  SummaryLink({
    required this.complaintId,
    required this.publicId,
    required this.publicReference,
    required this.department,
    required this.priority,
    required this.status,
    required this.summary,
  });

  factory SummaryLink.fromJson(Map<String, dynamic> json) {
    return SummaryLink(
      complaintId: json['complaint_id']?.toString() ?? '',
      publicId: json['public_id']?.toString() ?? '',
      publicReference: json['public_reference']?.toString() ?? '',
      department: json['department']?.toString() ?? 'General Administration',
      priority: json['priority']?.toString() ?? 'Medium',
      status: json['status']?.toString() ?? 'Submitted',
      summary: json['summary']?.toString() ?? '',
    );
  }
}
