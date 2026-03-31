class Campaign {
  final String id;
  final String title;
  final String description;
  final double? discountPercent;
  final bool isHappyHour;

  const Campaign({
    this.id = '',
    required this.title,
    required this.description,
    this.discountPercent,
    this.isHappyHour = false,
  });

  factory Campaign.fromJson(Map<String, dynamic> json) => Campaign(
    id: json['id'] as String? ?? '',
    title: json['title'] as String,
    description: json['description'] as String,
    discountPercent: (json['discountPercent'] as num?)?.toDouble(),
    isHappyHour: json['isHappyHour'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    if (discountPercent != null) 'discountPercent': discountPercent,
    'isHappyHour': isHappyHour,
  };
}
