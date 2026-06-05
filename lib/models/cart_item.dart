// lib/models/cart_item.dart
// DELETE the other CartItem definition and use ONLY this one

import 'package:cloud_firestore/cloud_firestore.dart';

class CartItem {
  final String productId;
  final String name;
  final double price;
  final String image;
  int quantity;
  final int discount;
  final String? size;
  final String? color;
  final String? documentId;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.image,
    required this.quantity,
    this.discount = 0,
    this.size,
    this.color,
    this.documentId,
  });

  factory CartItem.fromMap(Map<String, dynamic> map, String documentId) {
    return CartItem(
      productId: map['productId']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Unknown Product',
      price: (map['price'] ?? 0).toDouble(),
      image: map['image']?.toString() ?? '',
      quantity: (map['quantity'] ?? 1).toInt(),
      discount: (map['discount'] ?? 0).toInt(),
      size: map['size']?.toString(),
      color: map['color']?.toString(),
      documentId: documentId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'image': image,
      'quantity': quantity,
      'discount': discount,
      'size': size,
      'color': color,
      'addedAt': FieldValue.serverTimestamp(),
    };
  }

  // Helper method to calculate item total
  double get itemTotal => price * quantity;
  
  // Helper method to calculate discounted price
  double get discountedPrice => price * (1 - discount / 100);
  
  // Helper method to calculate savings per item
  double get savingsPerItem => price - discountedPrice;
  
  // Helper method to calculate total savings
  double get totalSavings => savingsPerItem * quantity;
  
  // Helper method to get formatted price
  String get formattedPrice => '₹${price.toStringAsFixed(2)}';
  
  // Helper method to get formatted discounted price
  String get formattedDiscountedPrice => '₹${discountedPrice.toStringAsFixed(2)}';
  
  // Helper method to get formatted savings
  String get formattedSavings => '₹${totalSavings.toStringAsFixed(2)}';
  
  // Helper method to get formatted item total
  String get formattedItemTotal => '₹${itemTotal.toStringAsFixed(2)}';
  
  // Check if item has discount
  bool get hasDiscount => discount > 0;
  
  // Get unique key for cart item (for identifying variants)
  String get uniqueKey => '${productId}_${size ?? ''}_${color ?? ''}';
  
  // Create a copy of this cart item with updated quantity
  CartItem copyWith({
    String? productId,
    String? name,
    double? price,
    String? image,
    int? quantity,
    int? discount,
    String? size,
    String? color,
    String? documentId,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      price: price ?? this.price,
      image: image ?? this.image,
      quantity: quantity ?? this.quantity,
      discount: discount ?? this.discount,
      size: size ?? this.size,
      color: color ?? this.color,
      documentId: documentId ?? this.documentId,
    );
  }
  
  // Compare two cart items for equality (for variant checking)
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CartItem &&
        other.productId == productId &&
        other.size == size &&
        other.color == color;
  }
  
  @override
  int get hashCode => Object.hash(productId, size, color);
  
  @override
  String toString() {
    return 'CartItem(productId: $productId, name: $name, price: $price, quantity: $quantity, size: $size, color: $color, discount: $discount)';
  }
}