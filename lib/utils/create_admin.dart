// lib/utils/create_admin.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminCreator {
  
  // Method 1: Simple Admin Creation
  static Future<void> createDefaultAdmin() async {
    try {
      // Check if admin already exists
      final adminQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .limit(1)
          .get();
      
      if (adminQuery.docs.isNotEmpty) {
        print('✅ Admin already exists: ${adminQuery.docs.first.data()['email']}');
        return;
      }
      
      // Create new admin
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: 'admin@meesho.com',
            password: 'Meeshoadmin@123',
          );
      
      // Set admin role in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'displayName': 'Super Admin',
            'email': 'admin@meesho.com',
            'phoneNumber': '9751867879',
            'role': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
          });
      
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('✅ Admin User Created Successfully!');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📧 Email: admin@meesho.com');
      print('🔑 Password: Admin@123456');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      
    } catch (e) {
      print('❌ Error creating admin: $e');
    }
  }
  
  // Method 2: Custom Admin Creation
  static Future<void> createCustomAdmin({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'displayName': name,
            'email': email,
            'phoneNumber': phone,
            'role': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
          });
      
      print('✅ Custom admin created: $email');
      
    } catch (e) {
      print('❌ Error: $e');
    }
  }
}