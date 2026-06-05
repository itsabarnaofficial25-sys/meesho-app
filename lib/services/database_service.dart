// lib/services/database_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/dress.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String productsCollection = 'products';

  // Get all dresses with real-time updates
  Stream<List<Dress>> getDresses() {
    return _firestore
        .collection(productsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  // Get featured dresses
  Stream<List<Dress>> getFeaturedDresses() {
    return _firestore
        .collection(productsCollection)
        .where('isFeatured', isEqualTo: true)
        .limit(10)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  // Search dresses
  Future<List<Dress>> searchDresses(String query) async {
    if (query.isEmpty) return [];
    
    // For better search, you might want to use Firebase Extensions or Algolia
    // This is a simple client-side search
    final snapshot = await _firestore
        .collection(productsCollection)
        .get();
    
    return snapshot.docs
        .where((doc) {
          final data = doc.data();
          final name = data['name']?.toString().toLowerCase() ?? '';
          final category = data['category']?.toString().toLowerCase() ?? '';
          final searchLower = query.toLowerCase();
          return name.contains(searchLower) || category.contains(searchLower);
        })
        .map((doc) => Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  // Get single dress
  Future<Dress?> getDressById(String id) async {
    try {
      DocumentSnapshot doc = await _firestore.collection(productsCollection).doc(id).get();
      if (doc.exists) {
        return Dress.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      print('Error getting dress: $e');
      return null;
    }
  }
}