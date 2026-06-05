// ignore_for_file: use_rethrow_when_possible, prefer_null_aware_operators

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/dress.dart';

class FavoriteProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Dress> _favoriteItems = [];
  bool _isLoading = false;
  String? _error;

  List<Dress> get favoriteItems => _favoriteItems;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get favoriteCount => _favoriteItems.length;

  // Load favorites from Firestore
  Future<void> loadFavorites() async {
    final user = _auth.currentUser;
    if (user == null) {
      _favoriteItems = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final querySnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('favorites')
          .orderBy('addedAt', descending: true)
          .get();

      _favoriteItems = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return Dress(
          id: doc.id,
          name: data['name']?.toString() ?? 'Unknown Product',
          description: data['description']?.toString() ?? '',
          price: (data['price'] ?? 0).toDouble(),
          originalPrice: (data['originalPrice'] ?? data['price'] ?? 0).toDouble(),
          image: data['image']?.toString() ?? '',
          images: List<String>.from(data['images'] ?? []),
          category: data['category']?.toString() ?? 'General',
          subCategory: data['subCategory']?.toString() ?? '',
          rating: (data['rating'] ?? 0).toDouble(),
          reviews: data['reviews']?.toInt() ?? 0,
          discount: data['discount']?.toInt() ?? 0,
          stock: data['stock']?.toInt() ?? 0,
          sizes: List<String>.from(data['sizes'] ?? []),
          colors: List<String>.from(data['colors'] ?? []),
          isFeatured: data['isFeatured'] ?? false,
          sellerId: data['sellerId']?.toString() ?? '',
          createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();

      _isLoading = false;
      notifyListeners();
      
      if (kDebugMode) {
        print('Loaded ${_favoriteItems.length} favorite items');
      }
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to load favorites: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error loading favorites: $e');
      }
    }
  }

  // Add to favorites (accepts Dress object)
  Future<bool> addFavorite(Dress product) async {
    final user = _auth.currentUser;
    if (user == null) {
      _error = 'Please login to add favorites';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      // Check if already in favorites
      final existingIndex = _favoriteItems.indexWhere((item) => item.id == product.id);
      if (existingIndex != -1) {
        _isLoading = false;
        notifyListeners();
        return true; // Already exists
      }

      // Add to Firestore
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('favorites')
          .doc(product.id)
          .set({
        'name': product.name,
        'description': product.description,
        'price': product.price,
        'originalPrice': product.originalPrice,
        'image': product.image,
        'images': product.images,
        'category': product.category,
        'subCategory': product.subCategory,
        'rating': product.rating,
        'reviews': product.reviews,
        'discount': product.discount,
        'stock': product.stock,
        'sizes': product.sizes,
        'colors': product.colors,
        'isFeatured': product.isFeatured,
        'sellerId': product.sellerId,
        'addedAt': FieldValue.serverTimestamp(),
      });

      // Add to local list
      _favoriteItems.insert(0, product);
      _isLoading = false;
      notifyListeners();

      if (kDebugMode) {
        print('Added ${product.name} to favorites');
      }
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to add to favorites: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error adding favorite: $e');
      }
      return false;
    }
  }

  // Remove from favorites by product ID
  Future<bool> removeFavorite(String productId) async {
    final user = _auth.currentUser;
    if (user == null) {
      _error = 'Please login to remove favorites';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      // Remove from Firestore
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('favorites')
          .doc(productId)
          .delete();

      // Remove from local list
      _favoriteItems.removeWhere((item) => item.id == productId);
      _isLoading = false;
      notifyListeners();

      if (kDebugMode) {
        print('Removed product $productId from favorites');
      }
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to remove from favorites: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error removing favorite: $e');
      }
      return false;
    }
  }

  // Toggle favorite (add if not exists, remove if exists)
  Future<bool> toggleFavorite(Dress product) async {
    if (isFavorite(product.id)) {
      return await removeFavorite(product.id);
    } else {
      return await addFavorite(product);
    }
  }

  // Check if product is in favorites
  bool isFavorite(String productId) {
    return _favoriteItems.any((item) => item.id == productId);
  }

  // Get favorite product by ID
  Dress? getFavoriteById(String productId) {
    try {
      return _favoriteItems.firstWhere((item) => item.id == productId);
    } catch (e) {
      return null;
    }
  }

  // Clear all favorites
  Future<bool> clearAllFavorites() async {
    final user = _auth.currentUser;
    if (user == null) {
      _error = 'Please login to clear favorites';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      final batch = _firestore.batch();
      final favoritesSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('favorites')
          .get();

      for (final doc in favoritesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      _favoriteItems.clear();
      _isLoading = false;
      notifyListeners();

      if (kDebugMode) {
        print('Cleared all favorites');
      }
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to clear favorites: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error clearing favorites: $e');
      }
      return false;
    }
  }

  // Get favorites by category
  List<Dress> getFavoritesByCategory(String category) {
    return _favoriteItems.where((item) => item.category == category).toList();
  }

  // Get total savings from favorites (sum of discounts)
  double getTotalSavings() {
    if (_favoriteItems.isEmpty) return 0.0;
    return _favoriteItems.fold(0.0, (sum, item) => 
        sum + ((item.originalPrice - item.price) * item.discount / 100));
  }

  // FIXED: Get average rating of favorites
  double getAverageRating() {
    if (_favoriteItems.isEmpty) return 0.0;
    
    // Ensure we're working with doubles
    double totalRating = 0.0;
    for (var item in _favoriteItems) {
      totalRating += item.rating.toDouble();
    }
    
    return totalRating / _favoriteItems.length;
  }

  // Alternative way using fold (also fixed)
  double getAverageRatingAlt() {
    if (_favoriteItems.isEmpty) return 0.0;
    
    final totalRating = _favoriteItems.fold<double>(
      0.0, 
      (sum, item) => sum + item.rating.toDouble()
    );
    
    return totalRating / _favoriteItems.length;
  }

  // Get rating distribution (for UI display)
  Map<int, int> getRatingDistribution() {
    final Map<int, int> distribution = {
      5: 0,
      4: 0,
      3: 0,
      2: 0,
      1: 0,
    };
    
    for (var item in _favoriteItems) {
      final rating = item.rating.round();
      if (distribution.containsKey(rating)) {
        distribution[rating] = (distribution[rating] ?? 0) + 1;
      }
    }
    
    return distribution;
  }

  // Get highest rated favorite
  Dress? getHighestRatedFavorite() {
    if (_favoriteItems.isEmpty) return null;
    return _favoriteItems.reduce((a, b) => a.rating > b.rating ? a : b);
  }

  // Get lowest rated favorite
  Dress? getLowestRatedFavorite() {
    if (_favoriteItems.isEmpty) return null;
    return _favoriteItems.reduce((a, b) => a.rating < b.rating ? a : b);
  }

  // Sync favorites with products (useful when product details update)
  Future<void> syncFavorites(List<Dress> allProducts) async {
    for (int i = 0; i < _favoriteItems.length; i++) {
      final updatedProduct = allProducts.firstWhere(
        (product) => product.id == _favoriteItems[i].id,
        orElse: () => _favoriteItems[i],
      );
      
      if (updatedProduct.id != _favoriteItems[i].id) {
        _favoriteItems[i] = updatedProduct;
      }
    }
    notifyListeners();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Dispose method
  @override
  void dispose() {
    _favoriteItems.clear();
    super.dispose();
  }
}