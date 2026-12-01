import '../utils/constants.dart';

class Product {
  final String id, name, category, image, description, unit;
  final int price, discount, stock, popularity;
  final double rating;
  final List<Map<String, dynamic>> reviews;
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.image,
    required this.description,
    required this.unit,
    required this.price,
    required this.discount,
    required this.stock,
    required this.popularity,
    required this.rating,
    this.reviews = const [],
  });
  int get salePrice => (price * (100 - discount) / 100).round();
  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'].toString(),
    name: j['name'] ?? 'Grocery item',
    category: j['category'] ?? 'Pantry',
    image: j['image'] ?? '',
    description: j['description'] ?? '',
    unit: j['unit'] ?? 'pack',
    price: toPaisa(j['price'] ?? 0),
    discount: j['discount'] ?? 0,
    stock: j['stock'] ?? 0,
    popularity: j['popularity'] ?? 0,
    rating: (j['rating'] as num? ?? 0).toDouble(),
    reviews: (j['reviews'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList(),
  );
}
