class ComplaintModel {
  final String id;
  final String clientSubmissionId;
  final String complaintText;
  final String translatedText;
  final String language;
  final String department;
  final String priority;
  final int confidence;
  final String reason;
  final double? latitude;
  final double? longitude;
  final String? locationText;
  final String? photoName;
  final String? videoName;
  final String? photoPath;
  final String? videoPath;
  final DateTime timestamp;
  final String status;
  final String syncStatus; // 'local', 'pending', 'synced', 'failed'
  final String? citizenId;
  final String? complaintName;
  final String? subject;
  final String? villageArea;

  ComplaintModel({
    required this.id,
    String? clientSubmissionId,
    required this.complaintText,
    String? translatedText,
    required this.language,
    required this.department,
    required this.priority,
    required this.confidence,
    required this.reason,
    this.latitude,
    this.longitude,
    this.locationText,
    this.photoName,
    this.videoName,
    this.photoPath,
    this.videoPath,
    required this.timestamp,
    this.status = 'Submitted',
    this.syncStatus = 'local',
    this.citizenId,
    this.complaintName,
    this.subject,
    this.villageArea,
  }) : clientSubmissionId = clientSubmissionId ?? id,
       translatedText = translatedText ?? complaintText;

  /// Returns a copy of [ComplaintModel] with updated fields.
  ComplaintModel copyWith({
    String? id,
    String? clientSubmissionId,
    String? complaintText,
    String? translatedText,
    String? language,
    String? department,
    String? priority,
    int? confidence,
    String? reason,
    double? latitude,
    double? longitude,
    String? locationText,
    String? photoName,
    String? videoName,
    String? photoPath,
    String? videoPath,
    DateTime? timestamp,
    String? status,
    String? syncStatus,
    String? citizenId,
    String? complaintName,
    String? subject,
    String? villageArea,
  }) {
    return ComplaintModel(
      id: id ?? this.id,
      clientSubmissionId: clientSubmissionId ?? this.clientSubmissionId,
      complaintText: complaintText ?? this.complaintText,
      translatedText: translatedText ?? this.translatedText,
      language: language ?? this.language,
      department: department ?? this.department,
      priority: priority ?? this.priority,
      confidence: confidence ?? this.confidence,
      reason: reason ?? this.reason,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationText: locationText ?? this.locationText,
      photoName: photoName ?? this.photoName,
      videoName: videoName ?? this.videoName,
      photoPath: photoPath ?? this.photoPath,
      videoPath: videoPath ?? this.videoPath,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      citizenId: citizenId ?? this.citizenId,
      complaintName: complaintName ?? this.complaintName,
      subject: subject ?? this.subject,
      villageArea: villageArea ?? this.villageArea,
    );
  }

  /// Serializes model to SharedPreferences local JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clientSubmissionId': clientSubmissionId,
      'complaintText': complaintText,
      'translatedText': translatedText,
      'language': language,
      'department': department,
      'priority': priority,
      'confidence': confidence,
      'reason': reason,
      'latitude': latitude,
      'longitude': longitude,
      'locationText': locationText,
      'photoName': photoName,
      'videoName': videoName,
      'photoPath': photoPath,
      'videoPath': videoPath,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'syncStatus': syncStatus,
      'citizenId': citizenId,
      'complaintName': complaintName,
      'subject': subject,
      'villageArea': villageArea,
    };
  }

  /// Deserializes model from SharedPreferences local JSON.
  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    final originalText = json['complaintText'] as String? ?? '';
    final idVal = json['id'] as String? ?? 'VCP-0000';
    return ComplaintModel(
      id: idVal,
      clientSubmissionId: json['clientSubmissionId'] as String? ?? idVal,
      complaintText: originalText,
      translatedText: json['translatedText'] as String? ?? originalText,
      language: json['language'] as String? ?? 'English',
      department: json['department'] as String? ?? 'General Administration',
      priority: json['priority'] as String? ?? 'Medium',
      confidence: (json['confidence'] as num?)?.toInt() ?? 70,
      reason: json['reason'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationText: json['locationText'] as String?,
      photoName: json['photoName'] as String?,
      videoName: json['videoName'] as String?,
      photoPath: json['photoPath'] as String?,
      videoPath: json['videoPath'] as String?,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: json['status'] as String? ?? 'Submitted',
      syncStatus: json['syncStatus'] as String? ?? 'local',
      citizenId: json['citizenId'] as String?,
      complaintName: json['complaintName'] as String?,
      subject: json['subject'] as String?,
      villageArea: json['villageArea'] as String?,
    );
  }

  /// Serializes model to Supabase Postgres database column names.
  Map<String, dynamic> toSupabaseJson() {
    final List<Map<String, String>> evidenceList = [];
    if (photoName != null && photoName!.isNotEmpty) {
      final map = <String, String>{'type': 'photo', 'name': photoName!};
      if (photoPath != null && photoPath!.isNotEmpty) {
        map['path'] = photoPath!;
      }
      evidenceList.add(map);
    }
    if (videoName != null && videoName!.isNotEmpty) {
      final map = <String, String>{'type': 'video', 'name': videoName!};
      if (videoPath != null && videoPath!.isNotEmpty) {
        map['path'] = videoPath!;
      }
      evidenceList.add(map);
    }

    final double aiConf = double.parse(
      ((confidence / 100.0).clamp(0.0, 1.0)).toStringAsFixed(2),
    );

    return {
      'client_submission_id': clientSubmissionId,
      'reference_code': id,
      'original_text': complaintText,
      'translated_text': translatedText,
      'language_code': language,
      'department': department,
      'priority': priority,
      'ai_confidence': aiConf,
      'ai_reasoning': reason,
      'latitude': latitude,
      'longitude': longitude,
      'location_text': locationText,
      'complaint_name': complaintName,
      'subject': subject,
      'village_area': villageArea,
      'evidence_metadata': evidenceList,
      'status': status,
      if (citizenId != null && citizenId!.isNotEmpty) 'citizen_id': citizenId,
    };
  }

  /// Factory constructing [ComplaintModel] from Supabase database record.
  factory ComplaintModel.fromSupabaseJson(Map<String, dynamic> json) {
    final origText =
        json['original_text'] as String? ??
        json['complaint_text'] as String? ??
        '';

    String idVal;
    final refCode = json['reference_code'] as String?;
    if (refCode != null && refCode.isNotEmpty) {
      idVal = refCode;
    } else if (json['complaint_number'] != null) {
      idVal = 'VCP-${json['complaint_number']}';
    } else {
      idVal = json['id']?.toString() ?? 'VCP-0000';
    }

    String? photo;
    String? video;
    String? pPath;
    String? vPath;
    final evidenceData = json['evidence_metadata'];
    if (evidenceData is List) {
      for (final item in evidenceData) {
        if (item is Map) {
          final type = item['type']?.toString();
          final name = item['name']?.toString();
          final path = item['path']?.toString();
          if (type == 'photo' && name != null && name.isNotEmpty) {
            photo = name;
            pPath = path;
          } else if (type == 'video' && name != null && name.isNotEmpty) {
            video = name;
            vPath = path;
          }
        }
      }
    }

    final num? rawAiConf =
        (json['ai_confidence'] ?? json['confidence']) as num?;
    int confVal;
    if (rawAiConf == null) {
      confVal = 70;
    } else if (rawAiConf <= 1.0) {
      confVal = (rawAiConf * 100).round();
    } else {
      confVal = rawAiConf.round();
    }

    return ComplaintModel(
      id: idVal,
      clientSubmissionId: json['client_submission_id'] as String? ?? idVal,
      complaintText: origText,
      translatedText: json['translated_text'] as String? ?? origText,
      language:
          json['language_code'] as String? ??
          json['language'] as String? ??
          'English',
      department: json['department'] as String? ?? 'General Administration',
      priority: json['priority'] as String? ?? 'Medium',
      confidence: confVal,
      reason:
          json['ai_reasoning'] as String? ?? json['reason'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationText:
          json['location_text'] as String? ?? json['locationText'] as String?,
      photoName:
          photo ??
          (json['photo_name'] as String? ?? json['photoName'] as String?),
      videoName:
          video ??
          (json['video_name'] as String? ?? json['videoName'] as String?),
      photoPath: pPath,
      videoPath: vPath,
      timestamp: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: json['status'] as String? ?? 'Submitted',
      syncStatus: 'synced',
      citizenId: json['citizen_id'] as String?,
      complaintName: json['complaint_name'] as String?,
      subject: json['subject'] as String?,
      villageArea: json['village_area'] as String?,
    );
  }
}
