class ModeratorComplaint {
  final String id;
  final int? complaintNumber;
  final String? referenceCode;
  final String originalText;
  final String translatedText;
  final String languageCode;
  final String department;
  final String priority;
  final String status;
  final String? villageArea;
  final String? subject;
  final String? locationText;
  final String? photoName;
  final String? photoPath;
  final String? videoName;
  final String? videoPath;
  final DateTime createdAt;

  ModeratorComplaint({
    required this.id,
    this.complaintNumber,
    this.referenceCode,
    required this.originalText,
    required this.translatedText,
    required this.languageCode,
    required this.department,
    required this.priority,
    required this.status,
    this.villageArea,
    this.subject,
    this.locationText,
    this.photoName,
    this.photoPath,
    this.videoName,
    this.videoPath,
    required this.createdAt,
  });

  factory ModeratorComplaint.fromJson(Map<String, dynamic> json) {
    final origText = (json['original_text'] ?? json['complaint_text'] ?? '')
        .toString();
    final transText = (json['translated_text'] ?? origText).toString();

    String? photoName;
    String? photoPath;
    String? videoName;
    String? videoPath;

    final evidenceData = json['evidence_metadata'];
    if (evidenceData is List) {
      for (final item in evidenceData) {
        if (item is Map) {
          final type = item['type']?.toString();
          final name = item['name']?.toString();
          final path = item['path']?.toString();

          if (type == 'photo') {
            if (name != null && name.isNotEmpty) photoName = name;
            if (path != null && path.isNotEmpty) photoPath = path;
          } else if (type == 'video') {
            if (name != null && name.isNotEmpty) videoName = name;
            if (path != null && path.isNotEmpty) videoPath = path;
          }
        }
      }
    }

    photoName ??= (json['photo_name'] ?? json['photoName'])?.toString();
    photoPath ??= (json['photo_path'] ?? json['photoPath'])?.toString();
    videoName ??= (json['video_name'] ?? json['videoName'])?.toString();
    videoPath ??= (json['video_path'] ?? json['videoPath'])?.toString();

    return ModeratorComplaint(
      id: json['id']?.toString() ?? '',
      complaintNumber: (json['complaint_number'] as num?)?.toInt(),
      referenceCode: json['reference_code']?.toString(),
      originalText: origText,
      translatedText: transText,
      languageCode: (json['language_code'] ?? json['language'] ?? 'English')
          .toString(),
      department: (json['department'] ?? 'General Administration').toString(),
      priority: (json['priority'] ?? 'Medium').toString(),
      status: (json['status'] ?? 'Submitted').toString(),
      villageArea: json['village_area']?.toString(),
      subject: json['subject']?.toString(),
      locationText: (json['location_text'] ?? json['locationText'])?.toString(),
      photoName: photoName,
      photoPath: photoPath,
      videoName: videoName,
      videoPath: videoPath,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
