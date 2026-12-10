class MeditationSession {
  final String clientId;
  final String mode; // 'chanting' or 'silent'
  final int chantCount;
  final int durationSeconds;
  final DateTime completedAt;
  final bool isSynced;

  const MeditationSession({
    required this.clientId,
    required this.mode,
    required this.chantCount,
    required this.durationSeconds,
    required this.completedAt,
    this.isSynced = false,
  });

  MeditationSession copyWith({bool? isSynced}) {
    return MeditationSession(
      clientId: clientId,
      mode: mode,
      chantCount: chantCount,
      durationSeconds: durationSeconds,
      completedAt: completedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toJson() => {
    'client_id': clientId,
    'mode': mode,
    'chant_count': chantCount,
    'duration_seconds': durationSeconds,
    'completed_at': completedAt.toUtc().toIso8601String(),
    'is_synced': isSynced,
  };

  factory MeditationSession.fromJson(Map<String, dynamic> json) {
    return MeditationSession(
      clientId: json['client_id'] as String,
      mode: json['mode'] as String,
      chantCount: (json['chant_count'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['duration_seconds'] as num).toInt(),
      completedAt: DateTime.parse(json['completed_at'] as String).toLocal(),
      isSynced: (json['is_synced'] as bool?) ?? false,
    );
  }
}
