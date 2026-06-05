// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageOrders extends StatefulWidget {
  const ManageOrders({Key? key}) : super(key: key);

  @override
  State<ManageOrders> createState() => _ManageOrdersState();
}

class _ManageOrdersState extends State<ManageOrders> {
  String _selectedFilter = 'All';

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Order status updated to $newStatus'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter Chips
        Container(
          height: 50,
          margin: EdgeInsets.all(16),
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: ['All', 'Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'].map((filter) {
              return Padding(
                padding: EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(filter),
                  selected: _selectedFilter == filter,
                  onSelected: (selected) {
                    setState(() {
                      _selectedFilter = selected ? filter : 'All';
                    });
                  },
                  selectedColor: Color(0xFFE91E63).withOpacity(0.2),
                  checkmarkColor: Color(0xFFE91E63),
                ),
              );
            }).toList(),
          ),
        ),
        
        // Orders List
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('orders')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: Color(0xFFE91E63)));
              }
              
              var orders = snapshot.data!.docs;
              
              if (_selectedFilter != 'All') {
                orders = orders.where((doc) => doc['status'] == _selectedFilter).toList();
              }
              
              if (orders.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart, size: 80, color: Colors.grey.shade300),
                      SizedBox(height: 16),
                      Text('No orders found', style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                );
              }
              
              return ListView.builder(
                padding: EdgeInsets.all(8),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  var order = orders[index];
                  var items = order['items'] as List? ?? [];
                  
                  return Card(
                    margin: EdgeInsets.all(8),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ExpansionTile(
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Color(0xFFE91E63).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.shopping_bag, color: Color(0xFFE91E63)),
                      ),
                      title: Text(
                        'Order #${order.id.substring(0, 8)}',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total: ₹${order['totalAmount']}'),
                          Text('Items: ${items.length}'),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getStatusColor(order['status']).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              order['status'],
                              style: TextStyle(
                                fontSize: 12,
                                color: _getStatusColor(order['status']),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            _formatDate(order['createdAt']),
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                      children: [
                        Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Customer Details
                              Text('Customer Details', style: TextStyle(fontWeight: FontWeight.bold)),
                              SizedBox(height: 8),
                              Text('User ID: ${order['userId']}'),
                              SizedBox(height: 16),
                              
                              // Order Items
                              Text('Order Items', style: TextStyle(fontWeight: FontWeight.bold)),
                              SizedBox(height: 8),
                              ListView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                itemCount: items.length,
                                itemBuilder: (context, i) {
                                  var item = items[i];
                                  return ListTile(
                                    leading: Icon(Icons.shopping_bag, size: 20),
                                    title: Text(item['name']),
                                    subtitle: Text('Qty: ${item['quantity']} | Size: ${item['size']}'),
                                    trailing: Text('₹${item['price'] * item['quantity']}'),
                                  );
                                },
                              ),
                              SizedBox(height: 16),
                              
                              // Update Status
                              Text('Update Status', style: TextStyle(fontWeight: FontWeight.bold)),
                              SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: ['Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'].map((status) {
                                  return ElevatedButton(
                                    onPressed: () => _updateOrderStatus(order.id, status),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: order['status'] == status ? Color(0xFFE91E63) : Colors.grey.shade200,
                                      foregroundColor: order['status'] == status ? Colors.white : Colors.black87,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    ),
                                    child: Text(status),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending': return Colors.orange;
      case 'Processing': return Colors.blue;
      case 'Shipped': return Colors.purple;
      case 'Delivered': return Colors.green;
      case 'Cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';
    DateTime date = timestamp.toDate();
    return '${date.day}/${date.month}/${date.year}';
  }
}