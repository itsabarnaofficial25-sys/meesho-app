// ignore_for_file: prefer_const_literals_to_create_immutables, deprecated_member_use, sized_box_for_whitespace, use_build_context_synchronously, prefer_const_constructors, prefer_final_fields, use_super_parameters, unused_field

import 'package:flutter/material.dart';
import '../screens/cart_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/categories_screen.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../providers/dress_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorite_provider.dart';
import 'profile_screen.dart';
import 'dress_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final PageController _bannerController = PageController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  int _currentBannerIndex = 0;
  int _currentBottomNavIndex = 0;
  bool _isListening = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Banner images
  final List<String> bannerImages = [
    'assets/images/slide_img/banner1.png',
    'assets/images/slide_img/banner2.png',
    'assets/images/slide_img/banner3.jpg',
    'assets/images/slide_img/banner4.webp',
  ];

  // Categories with images
  final List<Map<String, dynamic>> categories = [
    {'name': 'Women', 'image': 'assets/images/women/k1.jpeg', 'color': Color(0xFFFFE8E8)},
    {'name': 'Men', 'image': 'assets/images/men/s12.jpg', 'color': Color(0xFFE8F4FF)},
    {'name': 'Kids', 'image': 'assets/images/kids/kw1.webp', 'color': Color(0xFFF0FFE8)},
    {'name': 'Home', 'image': 'assets/images/home/h1.jpg', 'color': Color(0xFFFFF8E8)},
    {'name': 'Beauty', 'image': 'assets/images/beauty/beauty1.png', 'color': Color(0xFFF8E8FF)},
    {'name': 'Jewellery', 'image': 'assets/images/jewellery/j1.jpg', 'color': Color(0xFFFFF0E8)},
    {'name': 'Electronics', 'image': 'assets/images/electronics/e1.jpg', 'color': Color(0xFFE8FFFB)},
    {'name': 'Shoes', 'image': 'assets/images/shoes/s2.jpg', 'color': Color(0xFFF5E8FF)},
    {'name': 'Watches', 'image': 'assets/images/watches/w5.jfif', 'color': Color(0xFFFFF8E8)},
  ];

  @override
  void initState() {
    super.initState();
    _initSpeech();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dressProvider = Provider.of<DressProvider>(context, listen: false);
      dressProvider.loadDresses();
      dressProvider.loadFeaturedDresses();

      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      cartProvider.loadCartItems();

      final favoriteProvider = Provider.of<FavoriteProvider>(context, listen: false);
      favoriteProvider.loadFavorites();

      _startBannerAnimation();
    });
  }

  void _initSpeech() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (mounted) {
          setState(() {
            _isListening = status == 'listening';
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Speech error: $error'), backgroundColor: Colors.red),
          );
        }
      },
    );

    if (!available && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Speech recognition not available'), backgroundColor: Colors.orange),
      );
    }
  }

  void _startListening() async {
    if (_isListening) {
      await _speech.stop();
      return;
    }

    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        onResult: (result) {
          if (mounted) {
            setState(() {
              _searchController.text = result.recognizedWords;
            });
            if (result.finalResult) {
              _performSearch(result.recognizedWords);
            }
          }
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Speech recognition not available'), backgroundColor: Colors.red),
      );
    }
  }

  void _stopListening() async {
    await _speech.stop();
    if (mounted) setState(() => _isListening = false);
  }

  void _performSearch(String query) {
    if (query.isNotEmpty) {
      final dressProvider = Provider.of<DressProvider>(context, listen: false);
      dressProvider.searchDresses(query);
      _showSearchResults(query);
    }
  }

  void _showSearchResults(String query) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.7,
          width: double.maxFinite,
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Search Results for "$query"', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              Divider(),
              Expanded(
                child: Consumer<DressProvider>(
                  builder: (context, dressProvider, child) {
                    final results = dressProvider.filteredDresses;
                    if (dressProvider.isLoading) {
                      return Center(child: CircularProgressIndicator(color: Color(0xFFE91E63)));
                    }
                    if (results.isEmpty) {
                      return Center(child: Text('No products found'));
                    }
                    return ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final dress = results[index];
                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: dress.image.startsWith('http')
                                ? Image.network(dress.image, width: 50, height: 50, fit: BoxFit.cover)
                                : Image.asset(dress.image, width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Icon(Icons.image, size: 50)),
                          ),
                          title: Text(dress.name),
                          subtitle: Text('₹${dress.price}'),
                          trailing: Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (context) => DressDetailScreen(dress: dress)));
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Text('Notifications', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Spacer(),
                IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            Divider(),
            Expanded(
              child: ListView(
                children: [
                  _buildNotificationItem('Special Offer', 'Get 50% off on all women\'s dresses!', Icons.local_offer, Colors.orange),
                  _buildNotificationItem('Order Update', 'Your order #12345 has been shipped', Icons.local_shipping, Colors.green),
                  _buildNotificationItem('New Arrivals', 'Check out the latest fashion trends', Icons.new_releases, Colors.blue),
                  _buildNotificationItem('Price Drop', 'Prices reduced on electronics', Icons.arrow_downward, Colors.red),
                  _buildNotificationItem('Weekend Sale', 'Weekend specials live now!', Icons.celebration, Colors.purple),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationItem(String title, String message, IconData icon, Color color) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                SizedBox(height: 4),
                Text(message, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                SizedBox(height: 4),
                Text('2 hours ago', style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startBannerAnimation() {
    Future.delayed(Duration(seconds: 3), () {
      if (mounted && _bannerController.hasClients && _currentBottomNavIndex == 0) {
        int nextPage = _currentBannerIndex + 1;
        if (nextPage >= bannerImages.length) nextPage = 0;
        _bannerController.animateToPage(nextPage, duration: Duration(milliseconds: 500), curve: Curves.easeIn);
        _startBannerAnimation();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(
        index: _currentBottomNavIndex,
        children: [
          _buildHomeScreen(),
          CategoriesScreen(),
          FavoritesScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildHomeScreen() {
    return RefreshIndicator(
      onRefresh: () async {
        final dressProvider = Provider.of<DressProvider>(context, listen: false);
        await dressProvider.loadDresses();
        final cartProvider = Provider.of<CartProvider>(context, listen: false);
        await cartProvider.loadCartItems();
        final favoriteProvider = Provider.of<FavoriteProvider>(context, listen: false);
        await favoriteProvider.loadFavorites();
      },
      color: Color(0xFFE91E63),
      child: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            backgroundColor: Colors.white,
            elevation: 1,
            pinned: true,
            floating: true,
            title: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(color: Color(0xFFE91E63), borderRadius: BorderRadius.circular(6)),
                  child: Text('Fashion', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                SizedBox(width: 8),
                Text('World', style: TextStyle(color: Color(0xFFE91E63), fontWeight: FontWeight.bold, fontSize: 20)),
              ],
            ),
            actions: [
              IconButton(icon: Icon(Icons.notifications_none, color: Colors.black54), onPressed: _showNotifications),
              Consumer<CartProvider>(
                builder: (context, cartProvider, child) => Stack(
                  children: [
                    IconButton(icon: Icon(Icons.shopping_cart_outlined, color: Colors.black54), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => CartScreen()))),
                    if (cartProvider.totalItems > 0)
                      Positioned(
                        right: 8, top: 8,
                        child: Container(
                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                          constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                          child: Text(cartProvider.totalItems.toString(), style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(icon: Icon(Icons.person_outline, color: Colors.black54), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ProfileScreen()))),
            ],
          ),

          // Content
          SliverList(
            delegate: SliverChildListDelegate([
              // Search Bar
              Container(
                color: Color(0xFFF5F5F5),
                padding: EdgeInsets.all(12),
                child: Container(
                  height: 45,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
                  child: Row(
                    children: [
                      SizedBox(width: 12),
                      Icon(Icons.search, color: Colors.grey.shade500),
                      SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(hintText: 'Try "Kurti" or "Saree"', hintStyle: TextStyle(color: Colors.grey.shade500), border: InputBorder.none),
                          onSubmitted: _performSearch,
                        ),
                      ),
                      GestureDetector(
                        onTap: _isListening ? _stopListening : _startListening,
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 300),
                          height: 45,
                          width: 45,
                          decoration: BoxDecoration(
                            color: _isListening ? Colors.red : Color(0xFFE91E63),
                            borderRadius: BorderRadius.only(topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                          ),
                          child: Icon(_isListening ? Icons.mic_off : Icons.mic, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_isListening)
                Container(
                  color: Colors.red.shade50,
                  padding: EdgeInsets.all(8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mic, color: Colors.red, size: 16),
                      SizedBox(width: 8),
                      Text('Listening... Speak now', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),

              // Banner
              Container(
                height: 160,
                child: PageView.builder(
                  controller: _bannerController,
                  itemCount: bannerImages.length,
                  onPageChanged: (index) => setState(() => _currentBannerIndex = index),
                  itemBuilder: (context, index) => Container(
                    margin: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(image: AssetImage(bannerImages[index]), fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 8),

              // Banner Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(bannerImages.length, (index) => Container(
                  width: 8, height: 8,
                  margin: EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: _currentBannerIndex == index ? Color(0xFFE91E63) : Colors.grey.shade300),
                )),
              ),

              // Categories
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                    SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.9),
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => CategoriesScreen(selectedCategory: category['name']))),
                          child: Container(
                            decoration: BoxDecoration(color: category['color'], borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 60, height: 60,
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 4, offset: Offset(0, 2))]),
                                  child: ClipOval(
                                    child: category['image'] != null && category['image'].isNotEmpty
                                        ? Image.asset(category['image'], width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Icon(Icons.category, color: Color(0xFFE91E63), size: 30))
                                        : Icon(Icons.category, color: Color(0xFFE91E63), size: 30),
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(category['name'], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black87)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // Featured Products
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Featured Products', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 12),
                    Consumer<DressProvider>(
                      builder: (context, dressProvider, child) {
                        if (dressProvider.isLoading) {
                          return Center(child: CircularProgressIndicator(color: Color(0xFFE91E63)));
                        }
                        final products = dressProvider.allDresses.where((d) => d.isFeatured).toList();
                        if (products.isEmpty) {
                          return Center(child: Text('No featured products'));
                        }
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.7, crossAxisSpacing: 12, mainAxisSpacing: 12),
                          itemCount: products.length > 4 ? 4 : products.length,
                          itemBuilder: (context, index) {
                            final dress = products[index];
                            return GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => DressDetailScreen(dress: dress))),
                              child: Container(
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 8, offset: Offset(0, 2))]),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                      child: dress.image.startsWith('http')
                                          ? Image.network(dress.image, height: 150, width: double.infinity, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Container(height: 150, color: Colors.grey.shade200, child: Icon(Icons.image, size: 50)))
                                          : Image.asset(dress.image, height: 150, width: double.infinity, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Container(height: 150, color: Colors.grey.shade200, child: Icon(Icons.image, size: 50))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(dress.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                          SizedBox(height: 4),
                                          Text('₹${dress.price.toInt()}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFE91E63))),
                                          Row(
                                            children: [
                                              Icon(Icons.star, color: Colors.amber, size: 12),
                                              SizedBox(width: 2),
                                              Text(dress.rating.toString(), style: TextStyle(fontSize: 11)),
                                              SizedBox(width: 4),
                                              Text('(${dress.reviews})', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Consumer<FavoriteProvider>(
      builder: (context, favoriteProvider, child) {
        final favoriteCount = favoriteProvider.favoriteCount;
        return BottomNavigationBar(
          currentIndex: _currentBottomNavIndex,
          onTap: (index) => setState(() => _currentBottomNavIndex = index),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: Color(0xFFE91E63),
          unselectedItemColor: Colors.grey.shade600,
          items: [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.category_outlined), activeIcon: Icon(Icons.category), label: 'Categories'),
            BottomNavigationBarItem(
              icon: Stack(
                children: [
                  Icon(Icons.favorite_border_outlined),
                  if (favoriteCount > 0)
                    Positioned(
                      right: 0, top: 0,
                      child: Container(
                        padding: EdgeInsets.all(2),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                        constraints: BoxConstraints(minWidth: 14, minHeight: 14),
                        child: Text(favoriteCount.toString(), style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                      ),
                    ),
                ],
              ),
              activeIcon: Stack(
                children: [
                  Icon(Icons.favorite),
                  if (favoriteCount > 0)
                    Positioned(
                      right: 0, top: 0,
                      child: Container(
                        padding: EdgeInsets.all(2),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                        constraints: BoxConstraints(minWidth: 14, minHeight: 14),
                        child: Text(favoriteCount.toString(), style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                      ),
                    ),
                ],
              ),
              label: 'Favorites',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _bannerController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}