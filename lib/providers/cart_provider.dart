// lib/providers/cart_provider.dart

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/cart_item.dart';

class CartProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<CartItem> _cartItems = [];
  bool _isLoading = false;
  String? _error;

  List<CartItem> get cartItems => _cartItems;
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get totalItems => _cartItems.fold(0, (sum, item) => sum + item.quantity);
  
  // FIXED: Changed 0 to 0.0 for double operations
  double get totalAmount => _cartItems.fold(
      0.0, (sum, item) => sum + (item.price * item.quantity));
  
  // FIXED: Changed 0 to 0.0 for double operations
  double get totalSavings => _cartItems.fold(
      0.0, (sum, item) => sum + ((item.price * item.discount / 100) * item.quantity));

  // Load cart items from Firestore
  Future<void> loadCartItems() async {
    final user = _auth.currentUser;
    if (user == null) {
      _cartItems = [];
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
          .collection('cart')
          .orderBy('addedAt', descending: true)
          .get();

      _cartItems = querySnapshot.docs
          .map((doc) => CartItem.fromMap(doc.data(), doc.id))
          .toList();

      _isLoading = false;
      notifyListeners();
      
      if (kDebugMode) {
        print('Loaded ${_cartItems.length} cart items for user ${user.uid}');
      }
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to load cart: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error loading cart items: $e');
      }
    }
  }

  // Add item to cart from Map
  Future<bool> addToCart(Map<String, dynamic> product) async {
    final user = _auth.currentUser;
    if (user == null) {
      _error = 'Please login to add items to cart';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      final productId = product['id']?.toString() ?? product['productId']?.toString();
      if (productId == null || productId.isEmpty) {
        throw Exception('Product ID is required');
      }

      final size = product['size']?.toString();
      final color = product['color']?.toString();

      // Check if product already exists in cart with same size and color
      final existingItemIndex = _cartItems.indexWhere((item) => 
          item.productId == productId && 
          item.size == size && 
          item.color == color);

      if (existingItemIndex != -1) {
        // Update quantity if item exists
        final existingItem = _cartItems[existingItemIndex];
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc(existingItem.documentId)
            .update({
          'quantity': existingItem.quantity + 1,
        });
        
        if (kDebugMode) {
          print('Updated quantity for product $productId');
        }
      } else {
        // Add new item to cart
        final cartItem = CartItem(
          productId: productId,
          name: product['name']?.toString() ?? 'Unknown Product',
          price: (product['price'] ?? 0).toDouble(),
          image: product['image']?.toString() ?? '',
          quantity: product['quantity'] ?? 1,
          discount: product['discount'] ?? 0,
          size: size,
          color: color,
        );

        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .add(cartItem.toMap());
            
        if (kDebugMode) {
          print('Added new product $productId to cart');
        }
      }

      await loadCartItems();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to add to cart: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error adding to cart: $e');
      }
      return false;
    }
  }

  // Add item to cart from Dress object
  Future<bool> addToCartFromDress(dynamic dress, {String? size, String? color}) async {
    final user = _auth.currentUser;
    if (user == null) {
      _error = 'Please login to add items to cart';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      final productId = dress.id ?? dress['id'];
      final sizeToUse = size ?? (dress.size ?? dress['size']);
      final colorToUse = color ?? (dress.color ?? dress['color']);

      // Check if product exists in cart
      final existingItemIndex = _cartItems.indexWhere((item) => 
          item.productId == productId && 
          item.size == sizeToUse && 
          item.color == colorToUse);

      if (existingItemIndex != -1) {
        final existingItem = _cartItems[existingItemIndex];
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc(existingItem.documentId)
            .update({
          'quantity': existingItem.quantity + 1,
        });
      } else {
        final cartItem = CartItem(
          productId: productId,
          name: dress.name ?? dress['name'] ?? 'Unknown Product',
          price: (dress.price ?? dress['price'] ?? 0).toDouble(),
          image: dress.image ?? dress['image'] ?? '',
          quantity: 1,
          discount: dress.discount ?? dress['discount'] ?? 0,
          size: sizeToUse,
          color: colorToUse,
        );

        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .add(cartItem.toMap());
      }

      await loadCartItems();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to add to cart: $e';
      notifyListeners();
      return false;
    }
  }

  // Update quantity with size/color support
  Future<void> updateQuantity(
    String productId, 
    int newQuantity, {
    String? size,
    String? color,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      // Find the specific item with matching size and color
      final itemIndex = _cartItems.indexWhere((item) => 
          item.productId == productId && 
          item.size == size && 
          item.color == color);

      if (itemIndex == -1) return;

      final item = _cartItems[itemIndex];
      
      if (newQuantity <= 0) {
        // Remove item if quantity is 0 or less
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc(item.documentId)
            .delete();
      } else {
        // Update quantity
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc(item.documentId)
            .update({'quantity': newQuantity});
      }

      await loadCartItems();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to update quantity: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error updating quantity: $e');
      }
    }
  }

  // Remove item with size/color support
  Future<void> removeFromCart(
    String productId, {
    String? size,
    String? color,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      final itemIndex = _cartItems.indexWhere((item) => 
          item.productId == productId && 
          item.size == size && 
          item.color == color);

      if (itemIndex != -1) {
        final item = _cartItems[itemIndex];
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc(item.documentId)
            .delete();
      }

      await loadCartItems();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to remove from cart: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error removing from cart: $e');
      }
    }
  }

  // Remove item by document ID
  Future<void> removeByDocumentId(String documentId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .doc(documentId)
          .delete();

      await loadCartItems();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to remove item: $e';
      notifyListeners();
    }
  }

  // Clear all cart items
  Future<void> clearCart() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      final batch = _firestore.batch();
      final cartItemsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .get();

      for (final doc in cartItemsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      await loadCartItems();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to clear cart: $e';
      notifyListeners();
      if (kDebugMode) {
        print('Error clearing cart: $e');
      }
    }
  }

  // Get cart item by product ID
  CartItem? getCartItem(String productId, {String? size, String? color}) {
    try {
      return _cartItems.firstWhere((item) => 
          item.productId == productId && 
          item.size == size && 
          item.color == color);
    } catch (e) {
      return null;
    }
  }

  // Check if product is in cart
  bool isInCart(String productId, {String? size, String? color}) {
    return _cartItems.any((item) => 
        item.productId == productId && 
        item.size == size && 
        item.color == color);
  }

  // Get quantity of specific product
  int getQuantity(String productId, {String? size, String? color}) {
    final item = getCartItem(productId, size: size, color: color);
    return item?.quantity ?? 0;
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}