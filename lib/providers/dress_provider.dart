import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/dress.dart';
import '../services/database_service.dart';

class DressProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<Dress> _dresses = [];
  List<Dress> _filteredDresses = [];
  List<Dress> _featuredDresses = [];
  bool _isLoading = false;
  bool _isAdmin = false;
  String _error = '';
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedSortBy = 'Popular'; // Added sorting

  // Getters
  List<Dress> get dresses => _filteredDresses.isEmpty ? _dresses : _filteredDresses;
  List<Dress> get allDresses => _dresses;
  List<Dress> get filteredDresses => _filteredDresses;
  List<Dress> get featuredDresses => _featuredDresses;
  bool get isLoading => _isLoading;
  bool get isAdmin => _isAdmin;
  String get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get selectedSortBy => _selectedSortBy;
  int get totalProducts => _dresses.length;
  int get lowStockProducts => _dresses.where((d) => d.stock < 10).length;

  // Load all dresses (for users)
  Future<void> loadDresses() async {
    _setLoading(true);
    
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();
      
      _dresses = querySnapshot.docs.map((doc) {
        return Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
      
      _applyFilters();
      _applySorting();
      _setLoading(false);
    } catch (e) {
      _setError('Failed to load products: $e');
    }
  }

  // Load featured dresses (for users)
  Future<void> loadFeaturedDresses() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('products')
          .where('isFeatured', isEqualTo: true)
          .limit(10)
          .get();
      
      _featuredDresses = querySnapshot.docs.map((doc) {
        return Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
      
      notifyListeners();
    } catch (e) {
      print('Error loading featured: $e');
    }
  }

  // Load dresses for admin (with real-time updates)
  Stream<List<Dress>> getAdminDressesStream() {
    return FirebaseFirestore.instance
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  // Filter dresses by category
  void filterDressesByCategory(String category) {
    _selectedCategory = category;
    _applyFilters();
    _applySorting();
    notifyListeners();
  }

  // Sort dresses
  void sortDresses(String sortBy) {
    _selectedSortBy = sortBy;
    _applySorting();
    notifyListeners();
  }

  // Apply sorting to current filtered list
  void _applySorting() {
    final listToSort = _filteredDresses.isEmpty ? _dresses : _filteredDresses;
    
    switch (_selectedSortBy) {
      case 'Price: Low to High':
        _filteredDresses.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Price: High to Low':
        _filteredDresses.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Rating':
        _filteredDresses.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'Popular':
      default:
        _filteredDresses.sort((a, b) => b.reviews.compareTo(a.reviews));
        break;
    }
  }

  // Search dresses with real-time results
  void searchDresses(String query) {
    _searchQuery = query;
    
    if (query.isEmpty) {
      _applyFilters();
    } else {
      // Search within all dresses
      _filteredDresses = _dresses
          .where((dress) =>
              dress.name.toLowerCase().contains(query.toLowerCase()) ||
              dress.description.toLowerCase().contains(query.toLowerCase()) ||
              dress.category.toLowerCase().contains(query.toLowerCase()) ||
              dress.subCategory.toLowerCase().contains(query.toLowerCase()))
          .toList();
      
      // Apply category filter if selected
      if (_selectedCategory != 'All') {
        _filteredDresses = _filteredDresses
            .where((dress) => dress.category.toLowerCase() == _selectedCategory.toLowerCase())
            .toList();
      }
      
      _applySorting();
      notifyListeners();
    }
  }

  // Search dresses globally (for search screen)
  Future<List<Dress>> searchDressesGlobally(String query) async {
    if (query.isEmpty) return [];
    
    try {
      final results = _dresses.where((dress) =>
          dress.name.toLowerCase().contains(query.toLowerCase()) ||
          dress.description.toLowerCase().contains(query.toLowerCase()) ||
          dress.category.toLowerCase().contains(query.toLowerCase()) ||
          dress.subCategory.toLowerCase().contains(query.toLowerCase())
      ).toList();
      
      return results;
    } catch (e) {
      _setError('Search failed: $e');
      return [];
    }
  }

  // Get single dress by ID
  Dress? getDressById(String id) {
    try {
      return _dresses.firstWhere((dress) => dress.id == id);
    } catch (e) {
      return null;
    }
  }

  // Get recommended dresses (based on category)
  List<Dress> getRecommendedDresses(String category, {int limit = 5}) {
    return _dresses
        .where((dress) => dress.category == category)
        .take(limit)
        .toList();
  }

  // Get dresses by price range
  List<Dress> getDressesByPriceRange(double minPrice, double maxPrice) {
    return _dresses
        .where((dress) => dress.price >= minPrice && dress.price <= maxPrice)
        .toList();
  }

  // Get new arrivals (last 30 days)
  List<Dress> getNewArrivals() {
    final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));
    return _dresses
        .where((dress) => dress.createdAt.isAfter(thirtyDaysAgo))
        .toList();
  }

  // Admin Functions
  Future<bool> addDress(Dress dress) async {
    if (!_isAdmin) {
      _setError('Admin access required');
      return false;
    }
    
    _setLoading(true);
    
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(dress.id)
          .set(dress.toMap());
      
      await loadDresses();
      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Failed to add product: $e');
      return false;
    }
  }

  Future<bool> updateDress(Dress dress) async {
    if (!_isAdmin) {
      _setError('Admin access required');
      return false;
    }
    
    _setLoading(true);
    
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(dress.id)
          .update(dress.toMap());
      
      await loadDresses();
      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Failed to update product: $e');
      return false;
    }
  }

  Future<bool> deleteDress(String id) async {
    if (!_isAdmin) {
      _setError('Admin access required');
      return false;
    }
    
    _setLoading(true);
    
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(id)
          .delete();
      
      await loadDresses();
      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Failed to delete product: $e');
      return false;
    }
  }

  Future<bool> updateStock(String id, int newStock) async {
    if (!_isAdmin) {
      _setError('Admin access required');
      return false;
    }
    
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(id)
          .update({'stock': newStock});
      
      final index = _dresses.indexWhere((d) => d.id == id);
      if (index != -1) {
        final oldDress = _dresses[index];
        final updatedDress = Dress(
          id: oldDress.id,
          name: oldDress.name,
          description: oldDress.description,
          price: oldDress.price,
          originalPrice: oldDress.originalPrice,
          image: oldDress.image,
          images: oldDress.images,
          category: oldDress.category,
          subCategory: oldDress.subCategory,
          rating: oldDress.rating,
          reviews: oldDress.reviews,
          discount: oldDress.discount,
          stock: newStock,
          sizes: oldDress.sizes,
          colors: oldDress.colors,
          isFeatured: oldDress.isFeatured,
          sellerId: oldDress.sellerId,
          createdAt: oldDress.createdAt,
        );
        
        _dresses[index] = updatedDress;
        
        final filteredIndex = _filteredDresses.indexWhere((d) => d.id == id);
        if (filteredIndex != -1) {
          _filteredDresses[filteredIndex] = updatedDress;
        }
        
        notifyListeners();
      }
      
      return true;
    } catch (e) {
      _setError('Failed to update stock: $e');
      return false;
    }
  }

  Future<bool> toggleFeatured(String id) async {
    if (!_isAdmin) {
      _setError('Admin access required');
      return false;
    }
    
    try {
      final dress = getDressById(id);
      if (dress == null) return false;
      
      await FirebaseFirestore.instance
          .collection('products')
          .doc(id)
          .update({'isFeatured': !dress.isFeatured});
      
      await loadDresses();
      return true;
    } catch (e) {
      _setError('Failed to toggle featured: $e');
      return false;
    }
  }

  // Helper methods
  void _applyFilters() {
    if (_selectedCategory == 'All') {
      _filteredDresses = List.from(_dresses);
    } else {
      _filteredDresses = _dresses
          .where((dress) => dress.category.toLowerCase() == _selectedCategory.toLowerCase())
          .toList();
    }
    
    if (_searchQuery.isNotEmpty) {
      _filteredDresses = _filteredDresses
          .where((dress) => dress.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
    
    _applySorting();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    _isLoading = false;
    notifyListeners();
    
    Future.delayed(Duration(seconds: 3), () {
      if (_error == error) {
        clearError();
      }
    });
  }

  void clearError() {
    _error = '';
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    _selectedSortBy = 'Popular';
    _filteredDresses = [];
    _applyFilters();
    notifyListeners();
  }

  void setAdminMode(bool isAdmin) {
    _isAdmin = isAdmin;
    notifyListeners();
  }

  // Get dresses by category (for category screen)
  List<Dress> getDressesByCategory(String category) {
    return _dresses.where((dress) => dress.category == category).toList();
  }

  // Get categories with product counts
  Map<String, int> getCategoryCounts() {
    Map<String, int> counts = {};
    for (var dress in _dresses) {
      counts[dress.category] = (counts[dress.category] ?? 0) + 1;
    }
    return counts;
  }

  // Get price range of all products
  Map<String, double> getPriceRange() {
    if (_dresses.isEmpty) return {'min': 0, 'max': 0};
    
    double minPrice = _dresses.first.price;
    double maxPrice = _dresses.first.price;
    
    for (var dress in _dresses) {
      if (dress.price < minPrice) minPrice = dress.price;
      if (dress.price > maxPrice) maxPrice = dress.price;
    }
    
    return {'min': minPrice, 'max': maxPrice};
  }

  // Get total value of inventory
  double getTotalInventoryValue() {
    return _dresses.fold(0.0, (sum, dress) => sum + (dress.price * dress.stock));
  }

  // FIXED: Get average price of all products
  double getAveragePrice() {
    if (_dresses.isEmpty) return 0.0;
    
    // Method 1: Using fold with double initial value
    final total = _dresses.fold(0.0, (sum, dress) => sum + dress.price);
    return total / _dresses.length;
  }

  // Alternative method (more readable)
  double getAveragePriceAlt() {
    if (_dresses.isEmpty) return 0.0;
    
    double total = 0.0;
    for (var dress in _dresses) {
      total += dress.price;
    }
    return total / _dresses.length;
  }

  // Get median price
  double getMedianPrice() {
    if (_dresses.isEmpty) return 0.0;
    
    final sortedPrices = _dresses.map((d) => d.price).toList()..sort();
    final middle = sortedPrices.length ~/ 2;
    
    if (sortedPrices.length % 2 == 0) {
      return (sortedPrices[middle - 1] + sortedPrices[middle]) / 2;
    } else {
      return sortedPrices[middle];
    }
  }

  // Get price distribution (for analytics)
  Map<String, int> getPriceDistribution() {
    final distribution = {
      'Under ₹500': 0,
      '₹500 - ₹1000': 0,
      '₹1000 - ₹2000': 0,
      '₹2000 - ₹5000': 0,
      'Above ₹5000': 0,
    };
    
    for (var dress in _dresses) {
      if (dress.price < 500) {
        distribution['Under ₹500'] = (distribution['Under ₹500'] ?? 0) + 1;
      } else if (dress.price < 1000) {
        distribution['₹500 - ₹1000'] = (distribution['₹500 - ₹1000'] ?? 0) + 1;
      } else if (dress.price < 2000) {
        distribution['₹1000 - ₹2000'] = (distribution['₹1000 - ₹2000'] ?? 0) + 1;
      } else if (dress.price < 5000) {
        distribution['₹2000 - ₹5000'] = (distribution['₹2000 - ₹5000'] ?? 0) + 1;
      } else {
        distribution['Above ₹5000'] = (distribution['Above ₹5000'] ?? 0) + 1;
      }
    }
    
    return distribution;
  }

  // Refresh data from server
  Future<void> refresh() async {
    await loadDresses();
    await loadFeaturedDresses();
  }

  @override
  void dispose() {
    _dresses.clear();
    _filteredDresses.clear();
    _featuredDresses.clear();
    super.dispose();
  }
}