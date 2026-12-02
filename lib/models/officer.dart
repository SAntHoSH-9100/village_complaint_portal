class Officer {
  final String userId;
  final String displayName;
  final String? department;

  Officer({required this.userId, required this.displayName, this.department});

  factory Officer.fromJson(Map<String, dynamic> json) {
    return Officer(
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      displayName: (json['display_name'] ?? json['displayName'] ?? '')
          .toString(),
      department: json['department']?.toString(),
    );
  }
}
