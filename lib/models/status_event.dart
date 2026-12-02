class StatusEvent {
  final String id;
  final String? oldStatus;
  final String newStatus;
  final DateTime changedAt;

  StatusEvent({
    required this.id,
    this.oldStatus,
    required this.newStatus,
    required this.changedAt,
  });

  factory StatusEvent.fromJson(Map<String, dynamic> json) {
    final rawNewStatus = json['new_status'] ?? json['status'];
    final newStatusVal =
        (rawNewStatus != null && rawNewStatus.toString().isNotEmpty)
        ? rawNewStatus.toString()
        : 'Submitted';

    final rawChangedAt = json['changed_at']?.toString();
    final parsedDate = rawChangedAt != null
        ? DateTime.tryParse(rawChangedAt)
        : null;

    return StatusEvent(
      id: json['id']?.toString() ?? '',
      oldStatus: json['old_status']?.toString(),
      newStatus: newStatusVal,
      changedAt: parsedDate ?? DateTime.now(),
    );
  }
}
