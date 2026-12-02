class AssignmentInfo {
  final String officerName;
  final String? officerDepartment;
  final DateTime assignedOn;

  AssignmentInfo({
    required this.officerName,
    this.officerDepartment,
    required this.assignedOn,
  });

  factory AssignmentInfo.fromJson(Map<String, dynamic> json) {
    final rawDate =
        json['assigned_on']?.toString() ?? json['assignedOn']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();

    return AssignmentInfo(
      officerName: (json['officer_name'] ?? json['officerName'] ?? '')
          .toString(),
      officerDepartment:
          (json['officer_department'] ?? json['officerDepartment'])?.toString(),
      assignedOn: parsedDate,
    );
  }
}
