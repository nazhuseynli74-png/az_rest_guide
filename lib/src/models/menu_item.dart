class MenuItem {
  final String name;
  final String description;
  final double price;
  final String category;
  final String imageUrl;

  const MenuItem({
    required this.name,
    required this.description,
    required this.price,
    this.category = '',
    this.imageUrl = '',
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    name: json['name'] as String,
    description: json['description'] as String,
    price: (json['price'] as num).toDouble(),
    category: json['category'] as String? ?? '',
    imageUrl: json['imageUrl'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'category': category,
    'imageUrl': imageUrl,
  };
}
