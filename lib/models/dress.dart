// lib/models/dress.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Dress {
  final String id;
  final String name;
  final String description;
  final double price;
  final double originalPrice;
  final String image;
  final List<String> images;
  final String category;
  final String subCategory;
  final double rating;
  final int reviews;
  final int discount;
  final int stock;
  final List<String> sizes;
  final List<String> colors;
  final bool isFeatured;
  final String sellerId;
  final DateTime createdAt;

  Dress({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.originalPrice,
    required this.image,
    required this.images,
    required this.category,
    required this.subCategory,
    required this.rating,
    required this.reviews,
    required this.discount,
    required this.stock,
    required this.sizes,
    required this.colors,
    required this.isFeatured,
    required this.sellerId,
    required this.createdAt,
  });

  factory Dress.fromMap(Map<String, dynamic> map, String id) {
    return Dress(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      originalPrice: (map['originalPrice'] ?? map['price'] ?? 0).toDouble(),
      image: map['images'] != null && map['images'].isNotEmpty 
          ? map['images'][0] 
          : '',
      images: List<String>.from(map['images'] ?? []),
      category: map['category'] ?? '',
      subCategory: map['subCategory'] ?? '',
      rating: (map['rating'] ?? 0).toDouble(),
      reviews: map['reviews']?.toInt() ?? 0,
      discount: map['discount']?.toInt() ?? 0,
      stock: map['stock']?.toInt() ?? 0,
      sizes: List<String>.from(map['sizes'] ?? []),
      colors: List<String>.from(map['colors'] ?? []),
      isFeatured: map['isFeatured'] ?? false,
      sellerId: map['sellerId'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'originalPrice': originalPrice,
      'image': image,
      'images': images,
      'category': category,
      'subCategory': subCategory,
      'rating': rating,
      'reviews': reviews,
      'discount': discount,
      'stock': stock,
      'sizes': sizes,
      'colors': colors,
      'isFeatured': isFeatured,
      'sellerId': sellerId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}