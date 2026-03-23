class MenuItem {
  final String name;
  final String description;
  final double price;

  const MenuItem({
    required this.name,
    required this.description,
    required this.price,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    name: json['name'] as String,
    description: json['description'] as String,
    price: (json['price'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
  };
}
