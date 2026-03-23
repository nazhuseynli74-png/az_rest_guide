class Campaign {
  final String title;
  final String description;
  final double? discountPercent;
  final bool isHappyHour;

  const Campaign({
    required this.title,
    required this.description,
    this.discountPercent,
    this.isHappyHour = false,
  });

  factory Campaign.fromJson(Map<String, dynamic> json) => Campaign(
    title: json['title'] as String,
    description: json['description'] as String,
    discountPercent: (json['discountPercent'] as num?)?.toDouble(),
    isHappyHour: json['isHappyHour'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    if (discountPercent != null) 'discountPercent': discountPercent,
    'isHappyHour': isHappyHour,
  };
}
