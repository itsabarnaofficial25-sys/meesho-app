// ignore_for_file: sized_box_for_whitespace, deprecated_member_use, prefer_const_literals_to_create_immutables, prefer_const_constructors, use_build_context_synchronously, avoid_print, use_super_parameters

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/cart_provider.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({Key? key}) : super(key: key);

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();

  String _selectedPaymentMethod = 'cod';
  bool _isLoading = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          final data = userDoc.data();
          if (mounted) {
            setState(() {
              _nameController.text = data?['displayName'] ?? '';
              _phoneController.text = data?['phoneNumber'] ?? '';
              _addressController.text = data?['address'] ?? '';
            });
          }
        }
      } catch (e) {
        print('Error loading user data: $e');
      }
    }
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      if (cartProvider.cartItems.isEmpty) throw Exception('Cart is empty');

      final orderId = 'ORD${DateTime.now().millisecondsSinceEpoch}';
      final currentTime = DateTime.now();

      final orderData = {
        'orderId': orderId,
        'userId': user.uid,
        'userName': _nameController.text.trim(),
        'userPhone': _phoneController.text.trim(),
        'userAddress': _addressController.text.trim(),
        'userPincode': _pincodeController.text.trim(),
        'userCity': _cityController.text.trim(),
        'userState': _stateController.text.trim(),
        'items': cartProvider.cartItems.map((item) => {
          'productId': item.productId,
          'name': item.name,
          'price': item.price,
          'image': item.image,
          'quantity': item.quantity,
          'discount': item.discount,
          'size': item.size,
          'color': item.color,
        }).toList(),
        'totalAmount': cartProvider.totalAmount,
        'totalItems': cartProvider.totalItems,
        'paymentMethod': _selectedPaymentMethod,
        'orderStatus': 'pending',
        'paymentStatus': _selectedPaymentMethod == 'cod' ? 'pending' : 'pending',
        'createdAt': Timestamp.fromDate(currentTime),
        'updatedAt': Timestamp.fromDate(currentTime),
      };

      await _firestore.collection('orders').doc(orderId).set(orderData);
      await cartProvider.clearCart();

      if (mounted) {
        _showOrderSuccessDialog(orderId);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to place order: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showOrderSuccessDialog(String orderId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 30),
            SizedBox(width: 10),
            Text('Order Placed!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your order has been placed successfully!', style: TextStyle(fontSize: 16)),
            SizedBox(height: 10),
            Text('Order ID: $orderId', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text('You will receive a confirmation call shortly.'),
            SizedBox(height: 10),
            Text('Thank you for shopping with us!', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE91E63))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            child: Text('Continue Shopping', style: TextStyle(color: Color(0xFFE91E63))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    if (cartProvider.cartItems.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Checkout'),
          backgroundColor: Color(0xFFE91E63),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text('Your cart is empty', style: TextStyle(fontSize: 18)),
              SizedBox(height: 8),
              Text('Add items to proceed to checkout', style: TextStyle(color: Colors.grey)),
              SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFE91E63)),
                child: Text('Continue Shopping'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Checkout'),
        backgroundColor: Color(0xFFE91E63),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFFE91E63)),
                  SizedBox(height: 16),
                  Text('Placing your order...', style: TextStyle(fontSize: 16)),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAddressSection(),
                    SizedBox(height: 20),
                    _buildOrderSummary(cartProvider),
                    SizedBox(height: 20),
                    _buildPaymentSection(),
                    SizedBox(height: 30),
                    _buildPlaceOrderButton(cartProvider),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAddressSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, color: Color(0xFFE91E63)),
                SizedBox(width: 8),
                Text('Delivery Address', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Full Name *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: Icon(Icons.person),
              ),
              validator: (value) => value == null || value.trim().isEmpty ? 'Please enter your name' : null,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: InputDecoration(
                labelText: 'Phone Number *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Please enter phone number';
                if (value.trim().length != 10) return 'Enter valid 10-digit number';
                return null;
              },
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Full Address *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty ? 'Please enter address' : null,
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _pincodeController,
                    decoration: InputDecoration(
                      labelText: 'Pincode *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Please enter pincode';
                      if (value.trim().length != 6) return 'Enter valid 6-digit pincode';
                      return null;
                    },
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _cityController,
                    decoration: InputDecoration(
                      labelText: 'City *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty ? 'Please enter city' : null,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _stateController,
              decoration: InputDecoration(
                labelText: 'State *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (value) => value == null || value.trim().isEmpty ? 'Please enter state' : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary(CartProvider cartProvider) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shopping_bag, color: Color(0xFFE91E63)),
                SizedBox(width: 8),
                Text('Order Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: cartProvider.cartItems.length,
              itemBuilder: (context, index) {
                final item = cartProvider.cartItems[index];
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[100],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: item.image.startsWith('http')
                              ? Image.network(item.image, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Icon(Icons.image))
                              : Image.asset(item.image, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Icon(Icons.image)),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500), maxLines: 2),
                            SizedBox(height: 4),
                            Text('Qty: ${item.quantity}', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            if (item.size != null) Text('Size: ${item.size}', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Text(
                        '₹${(item.price * item.quantity).toStringAsFixed(2)}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                );
              },
            ),
            Divider(),
            _buildSummaryRow('Total Items:', '${cartProvider.totalItems}'),
            _buildSummaryRow('Subtotal:', '₹${cartProvider.totalAmount.toStringAsFixed(2)}'),
            _buildSummaryRow('Shipping:', 'FREE', isFree: true),
            Divider(),
            _buildSummaryRow('Total Amount:', '₹${cartProvider.totalAmount.toStringAsFixed(2)}', isTotal: true),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isFree = false, bool isTotal = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: isTotal ? 16 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal)),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isFree ? Colors.green : (isTotal ? Color(0xFFE91E63) : Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.payment, color: Color(0xFFE91E63)),
                SizedBox(width: 8),
                Text('Payment Method', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: 12),
            _buildPaymentOption(value: 'cod', title: 'Cash on Delivery', subtitle: 'Pay when you receive', icon: Icons.money),
            _buildPaymentOption(value: 'card', title: 'Credit/Debit Card', subtitle: 'Pay securely with card', icon: Icons.credit_card),
            _buildPaymentOption(value: 'upi', title: 'UPI Payment', subtitle: 'Pay using UPI apps', icon: Icons.payment),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption({required String value, required String title, required String subtitle, required IconData icon}) {
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Container(
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: _selectedPaymentMethod == value ? Color(0xFFE91E63) : Colors.grey.shade300, width: _selectedPaymentMethod == value ? 2 : 1),
          borderRadius: BorderRadius.circular(8),
          color: _selectedPaymentMethod == value ? Color(0xFFE91E63).withOpacity(0.05) : Colors.white,
        ),
        child: Row(
          children: [
            Icon(icon, color: Color(0xFFE91E63), size: 24),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w500)),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Radio<String>(value: value, groupValue: _selectedPaymentMethod, onChanged: (val) => setState(() => _selectedPaymentMethod = val!), activeColor: Color(0xFFE91E63)),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceOrderButton(CartProvider cartProvider) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFE91E63),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _isLoading ? null : _placeOrder,
        child: _isLoading
            ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_bag, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('PLACE ORDER - ₹${cartProvider.totalAmount.toStringAsFixed(2)}', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _pincodeController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    super.dispose();
  }
}