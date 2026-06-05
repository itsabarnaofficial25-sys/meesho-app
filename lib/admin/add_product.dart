// lib/admin/add_product.dart (Complete Web-Compatible Version)

import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AddProduct extends StatefulWidget {
  const AddProduct({Key? key}) : super(key: key);

  @override
  State<AddProduct> createState() => _AddProductState();
}

class _AddProductState extends State<AddProduct> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _stockController = TextEditingController();
  final _discountController = TextEditingController();
  
  String _selectedCategory = 'Women';
  String _selectedSubCategory = 'Sarees';
  List<String> _selectedSizes = [];
  List<String> _selectedColors = [];
  
  // Web image handling
  List<html.File> _webImages = [];
  List<String> _imagePreviewUrls = [];
  
  bool _isLoading = false;
  
  final List<String> categories = ['Women', 'Men', 'Kids', 'Home', 'Beauty', 'Electronics'];
  
  final Map<String, List<String>> subCategories = {
    'Women': ['Sarees', 'Kurtis', 'Dresses', 'Tops', 'Leggings', 'Jeans'],
    'Men': ['Shirts', 'T-Shirts', 'Jeans', 'Trousers', 'Ethnic Wear'],
    'Kids': ['Boys', 'Girls', 'Infants', 'Accessories'],
    'Home': ['Bedding', 'Bath', 'Decor', 'Kitchen', 'Storage'],
    'Beauty': ['Makeup', 'Skincare', 'Haircare', 'Fragrances'],
    'Electronics': ['Mobiles', 'Laptops', 'Accessories', 'Audio'],
  };

  final List<String> availableSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
  final List<String> availableColors = ['Red', 'Blue', 'Green', 'Black', 'White', 'Yellow', 'Pink', 'Purple'];

  Future<void> _pickImages() async {
    final html.FileUploadInputElement uploadInput = html.FileUploadInputElement();
    uploadInput.multiple = true;
    uploadInput.accept = 'image/*';
    uploadInput.click();
    
    uploadInput.onChange.listen((e) {
      final files = uploadInput.files;
      if (files != null && files.isNotEmpty) {
        setState(() {
          _webImages.addAll(files);
          // Create preview URLs
          for (var file in files) {
            _imagePreviewUrls.add(html.Url.createObjectUrl(file));
          }
        });
      }
    });
  }

  void _removeImage(int index) {
    setState(() {
      // Revoke URL to avoid memory leaks
      html.Url.revokeObjectUrl(_imagePreviewUrls[index]);
      _webImages.removeAt(index);
      _imagePreviewUrls.removeAt(index);
    });
  }

  Future<List<String>> _uploadImages() async {
    List<String> imageUrls = [];
    
    for (int i = 0; i < _webImages.length; i++) {
      final file = _webImages[i];
      final fileName = DateTime.now().millisecondsSinceEpoch.toString() + '_$i.jpg';
      final ref = FirebaseStorage.instance.ref().child('products/$fileName');
      
      await ref.putBlob(file);
      final url = await ref.getDownloadURL();
      imageUrls.add(url);
    }
    
    return imageUrls;
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill all fields'), backgroundColor: Colors.red),
      );
      return;
    }
    
    if (_webImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please add at least one product image'), backgroundColor: Colors.red),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFFE91E63)),
              SizedBox(height: 16),
              Text('Uploading images...'),
            ],
          ),
        ),
      );
      
      // Upload images
      List<String> imageUrls = await _uploadImages();
      
      // Save to Firestore
      await FirebaseFirestore.instance.collection('products').add({
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price': double.parse(_priceController.text),
        'originalPrice': double.parse(_originalPriceController.text),
        'category': _selectedCategory,
        'subCategory': _selectedSubCategory,
        'images': imageUrls,
        'sizes': _selectedSizes,
        'colors': _selectedColors,
        'stock': int.parse(_stockController.text),
        'discountPercentage': int.parse(_discountController.text),
        'rating': 0.0,
        'reviews': 0,
        'sellerId': FirebaseAuth.instance.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'isFeatured': false,
      });
      
      // Close loading dialog
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product added successfully!'), backgroundColor: Colors.green),
      );
      
      // Clear form
      _clearForm();
      
    } catch (e) {
      // Close loading dialog if open
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  void _clearForm() {
    _nameController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _originalPriceController.clear();
    _stockController.clear();
    _discountController.clear();
    
    // Clear images
    for (var url in _imagePreviewUrls) {
      html.Url.revokeObjectUrl(url);
    }
    setState(() {
      _webImages.clear();
      _imagePreviewUrls.clear();
      _selectedSizes.clear();
      _selectedColors.clear();
    });
  }

  @override
  void dispose() {
    // Clean up object URLs
    for (var url in _imagePreviewUrls) {
      html.Url.revokeObjectUrl(url);
    }
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _stockController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add New Product'),
        backgroundColor: Color(0xFFE91E63),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFFE91E63)))
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildImageSection(),
                    SizedBox(height: 20),
                    _buildProductForm(),
                    SizedBox(height: 30),
                    _buildSubmitButton(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Product Images', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        GestureDetector(
          onTap: _pickImages,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey, width: 1.5),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey[50],
            ),
            child: _webImages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Click to add product images', style: TextStyle(color: Colors.grey)),
                        Text('(JPG, PNG, WebP)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _webImages.length,
                    itemBuilder: (context, index) {
                      return Stack(
                        children: [
                          Container(
                            margin: EdgeInsets.all(4),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _imagePreviewUrls[index],
                                width: 140,
                                height: 140,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => _removeImage(index),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.close, color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
        if (_webImages.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              '${_webImages.length} image(s) selected',
              style: TextStyle(fontSize: 12, color: Colors.green),
            ),
          ),
      ],
    );
  }

  Widget _buildProductForm() {
    return Column(
      children: [
        TextFormField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: 'Product Name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            prefixIcon: Icon(Icons.label, color: Color(0xFFE91E63)),
          ),
          validator: (value) => value == null || value.isEmpty ? 'Required' : null,
        ),
        SizedBox(height: 16),
        TextFormField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Description',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            prefixIcon: Icon(Icons.description, color: Color(0xFFE91E63)),
            alignLabelWithHint: true,
          ),
          validator: (value) => value == null || value.isEmpty ? 'Required' : null,
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _priceController,
                decoration: InputDecoration(
                  labelText: 'Price',
                  prefixIcon: Icon(Icons.currency_rupee, color: Color(0xFFE91E63), size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _originalPriceController,
                decoration: InputDecoration(
                  labelText: 'MRP',
                  prefixIcon: Icon(Icons.currency_rupee, color: Colors.grey, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _discountController,
                decoration: InputDecoration(
                  labelText: 'Discount %',
                  prefixIcon: Icon(Icons.percent, color: Colors.orange, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _stockController,
                decoration: InputDecoration(
                  labelText: 'Stock',
                  prefixIcon: Icon(Icons.inventory, color: Colors.green, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedCategory,
          decoration: InputDecoration(
            labelText: 'Category',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            prefixIcon: Icon(Icons.category, color: Color(0xFFE91E63)),
          ),
          items: categories.map((category) {
            return DropdownMenuItem(value: category, child: Text(category));
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedCategory = value!;
              _selectedSubCategory = subCategories[value]![0];
            });
          },
        ),
        SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedSubCategory,
          decoration: InputDecoration(
            labelText: 'Sub Category',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          items: subCategories[_selectedCategory]!.map((subCategory) {
            return DropdownMenuItem(value: subCategory, child: Text(subCategory));
          }).toList(),
          onChanged: (value) => setState(() => _selectedSubCategory = value!),
        ),
        SizedBox(height: 16),
        Text('Sizes:', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: availableSizes.map((size) {
            return FilterChip(
              label: Text(size),
              selected: _selectedSizes.contains(size),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedSizes.add(size);
                  } else {
                    _selectedSizes.remove(size);
                  }
                });
              },
              selectedColor: Color(0xFFE91E63).withOpacity(0.2),
              checkmarkColor: Color(0xFFE91E63),
            );
          }).toList(),
        ),
        SizedBox(height: 16),
        Text('Colors:', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: availableColors.map((color) {
            return FilterChip(
              label: Text(color),
              selected: _selectedColors.contains(color),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedColors.add(color);
                  } else {
                    _selectedColors.remove(color);
                  }
                });
              },
              selectedColor: Color(0xFFE91E63).withOpacity(0.2),
              checkmarkColor: Color(0xFFE91E63),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _saveProduct,
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFE91E63),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text('SAVE PRODUCT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}