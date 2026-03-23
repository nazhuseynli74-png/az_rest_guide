class AnalyticsEvent {
  final String type;
  final String detail;
  final DateTime createdAt;

  AnalyticsEvent({
    required this.type,
    required this.detail,
    required this.createdAt,
  });

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) => AnalyticsEvent(
        type: json['type'] as String,
        detail: json['detail'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'detail': detail,
        'createdAt': createdAt.toIso8601String(),
      };
}
