import 'dart:async';
import 'package:http_parser/http_parser.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

void openOrdersFromNotification(RemoteMessage message) {
  if (message.data['type'] != 'new_order') return;

  navigatorKey.currentState?.push(
    MaterialPageRoute(
      builder: (context) => const ManageOrdersPage(),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: kIsWeb
        ? const FirebaseOptions(
            apiKey: 'AIzaSyCv7VHqqfiiK09i02xZcfA1CLzDGrj_ZM8',
            authDomain: 'bloom-and-root-e3394.firebaseapp.com',
            projectId: 'bloom-and-root-e3394',
            storageBucket: 'bloom-and-root-e3394.firebasestorage.app',
            messagingSenderId: '30636783430',
            appId: '1:30636783430:web:6f161895350689ba67d747',
          )
        : const FirebaseOptions(
            apiKey: 'AIzaSyBMhZizGpCRlGLcIVxt0HpPeU0OXpoDjog',
            appId: '1:30636783430:android:63f7e2475c26c63f67d747',
            messagingSenderId: '30636783430',
            projectId: 'bloom-and-root-e3394',
            storageBucket: 'bloom-and-root-e3394.firebasestorage.app',
          ),
  );


if (!kIsWeb) {
  await FirebaseMessaging.instance.requestPermission();

  // Save the customer's notification token when signed in.
  FirebaseAuth.instance.authStateChanges().listen((user) async {
    if (user == null) return;

    final token = await FirebaseMessaging.instance.getToken();

    if (token == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('devices')
        .doc(token)
        .set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    
    debugPrint('Customer notification token saved.');
  });

  // Save updated tokens when Firebase refreshes them.
  FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('devices')
        .doc(token)
        .set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  FirebaseMessaging.onMessageOpenedApp.listen(
    openOrdersFromNotification,
  );

  final initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();

  if (initialMessage != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      openOrdersFromNotification(initialMessage);
    });
  }
}

  runApp(const BloomAndRootApp());
}

const plum = Color(0xFF68447D);
const lavender = Color(0xFFF1EAF5);
const ink = Color(0xFF302638);
const muted = Color(0xFF827887);
const cream = Color(0xFFFCFAF8);

class BloomAndRootApp extends StatelessWidget {
  const BloomAndRootApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
  navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Bloom and Root',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: plum, primary: plum),
        fontFamily: 'Arial',
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: ink,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const StoreHomePage(),
    );
  }
}

class Product {
  final String name;
  final String id;
  final String category;
  final String description;
  final String price;
  final IconData icon;
  final Color color;
  final String imageUrl;

  const Product(
    this.name,
    this.id,
    this.category,
    this.description,
    this.price,
    this.icon,
    this.color,
    this.imageUrl,
  );

  factory Product.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    final category = (data['category'] ?? 'Skincare').toString();
    final rawPrice = data['price'];
    final price = rawPrice is num
        ? rawPrice.toStringAsFixed(0)
        : '0';

    return Product(
      (data['name'] ?? '').toString(),
      id,
      category,
      (data['description'] ?? '').toString(),
      '₦$price',
      category == 'Perfumes'
          ? Icons.local_florist_outlined
          : Icons.spa_outlined,
      category == 'Perfumes'
          ? const Color(0xFFF0DDE7)
          : const Color(0xFFE9DDEB),
      (data['imageUrl'] ?? '').toString(),
    );
  }
}

class ProductReview {
  final String id;
  final String customerName;
  final String comment;
  final int rating;
  final DateTime date;

  ProductReview({
    required this.id,
    required this.customerName,
    required this.comment,
    required this.rating,
    required this.date,
  });

  factory ProductReview.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return ProductReview(
      id: id,
      customerName: (data['customerName'] ?? 'Customer').toString(),
      comment: (data['comment'] ?? '').toString(),
      rating: (data['rating'] ?? 5) as int,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class StoreHomePage extends StatefulWidget {
  const StoreHomePage({super.key});

  @override
  State<StoreHomePage> createState() => _StoreHomePageState();
}

class _StoreHomePageState extends State<StoreHomePage> {
  int selectedTab = 0;
  String selectedCategory = 'All';
  String searchQuery = '';
  final FocusNode searchFocusNode = FocusNode();
  final ScrollController shopScrollController =
    ScrollController();

  final List<Product> cart = [];
  final List<Product> wishlist = [];
  StreamSubscription<User?>? authSubscription;
    Product productFromWishlist(
  Map<String, dynamic> data,
  String id,
) {
  final category = (data['category'] ?? 'Skincare').toString();

  return Product(
    (data['name'] ?? '').toString(),
    id,
    category,
    (data['description'] ?? '').toString(),
    (data['price'] ?? '').toString(),
    category == 'Perfumes'
        ? Icons.local_florist_outlined
        : Icons.spa_outlined,
    category == 'Perfumes'
        ? const Color(0xFFF0DDE7)
        : const Color(0xFFE9DDEB),
    (data['imageUrl'] ?? '').toString(),
  );
}

Future<void> loadWishlist() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    if (mounted) {
      setState(() => wishlist.clear());
    }
    return;
  }

  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .get();

    if (!mounted) return;

    setState(() {
      wishlist
        ..clear()
        ..addAll(
          snapshot.docs.map(
            (doc) => productFromWishlist(doc.data(), doc.id),
          ),
        );
    });
  } catch (e) {
    debugPrint('Could not load wishlist: $e');
  }
}
    
void addToCart(Product product) {
  final oldOffset = shopScrollController.hasClients
      ? shopScrollController.offset
      : 0.0;

  setState(() {
    cart.add(product);
  });

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && shopScrollController.hasClients) {
      final maxOffset =
          shopScrollController.position.maxScrollExtent;

      shopScrollController.jumpTo(
        oldOffset.clamp(0.0, maxOffset).toDouble(),
      );
    }
  });

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${product.name} added to your bag'),
      backgroundColor: plum,
    ),
  );
}
    
Future<void> toggleWishlist(Product product) async {
  final user = FirebaseAuth.instance.currentUser;

  final alreadySaved =
      wishlist.any((item) => item.id == product.id);

  setState(() {
    if (alreadySaved) {
      wishlist.removeWhere((item) => item.id == product.id);
    } else {
      wishlist.add(product);
    }
  });

  // Guests keep their wishlist locally.
  if (user == null) return;

  final wishlistRef = FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('wishlist')
      .doc(product.id);

  try {
    if (alreadySaved) {
      await wishlistRef.delete();
    } else {
      await wishlistRef.set({
        'name': product.name,
        'category': product.category,
        'description': product.description,
        'price': product.price,
        'imageUrl': product.imageUrl,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not save your wishlist. Please try again.'),
      ),
    );
  }
}
 
Future<void> submitProductReview({
  required Product product,
  required String customerName,
  required String comment,
  required int rating,
}) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please sign in to submit a review.'),
      ),
    );
    return;
  }

  try {
    await FirebaseFirestore.instance
        .collection('products')
        .doc(product.id)
        .collection('reviews')
        .add({
      'customerUid': user.uid,
      'customerName': customerName,
      'comment': comment,
      'rating': rating,
      'date': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your review was submitted successfully!'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not submit your review. Please try again.'),
      ),
    );
  }
}

void openProductReviews(Product product) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => ProductReviewsPage(
        product: product,
      ),
    ),
  );
}

  Stream<QuerySnapshot<Map<String, dynamic>>> get productStream =>
      FirebaseFirestore.instance.collection('products').snapshots();

  Widget _buildWishlist() {
  if (wishlist.isEmpty) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border,
            size: 65,
            color: plum,
          ),
          SizedBox(height: 12),
          Text(
            'Your wishlist is empty',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
          SizedBox(height: 6),
          Text('Save your favourite products here.'),
        ],
      ),
    );
  }

  return GridView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: wishlist.length,
    gridDelegate:
        const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 14,
      childAspectRatio: .62,
    ),
    itemBuilder: (context, index) {
  final product = wishlist[index];

  return ProductCard(
    product: product,
    isWishlisted: true,
    onWishlist: () => toggleWishlist(product),
    onReviews: () => openProductReviews(product),
    onAdd: () => addToCart(product),
    onAddQuantity: (quantity) {
      for (int i = 0; i < quantity; i++) {
        addToCart(product);
      }
    },
  );
},
  );
}
@override
void initState() {
  super.initState();

  authSubscription =
      FirebaseAuth.instance.authStateChanges().listen((user) {
    loadWishlist();
  });
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('BLOOM AND ROOT',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    color: plum)),
            Text('SKINCARE  •  PERFUMES',
                style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.6,
                    color: muted,
                    fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Shopping bag',
            onPressed: () => setState(() => selectedTab = 1),
            icon: Badge(
              isLabelVisible: cart.isNotEmpty,
              label: Text('${cart.length}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
  index: selectedTab,
  children: [
    _buildShop(),
    CartPage(
      cart: cart,
      onRemove: (p) {
        setState(() {
          cart.remove(p);
        });
      },
      onAdd: (p) {
        setState(() {
          cart.add(p);
        });
      },
    ),
    _buildWishlist(),
    const AccountPage(),
  ],
),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (value) => setState(() => selectedTab = value),
        backgroundColor: Colors.white,
        indicatorColor: lavender,
        destinations: const [
  NavigationDestination(
    icon: Icon(Icons.storefront_outlined),
    selectedIcon: Icon(Icons.storefront),
    label: 'Shop',
  ),
  NavigationDestination(
    icon: Icon(Icons.shopping_bag_outlined),
    label: 'Bag',
  ),
  NavigationDestination(
    icon: Icon(Icons.favorite_border),
    selectedIcon: Icon(Icons.favorite),
    label: 'Wishlist',
  ),
  NavigationDestination(
    icon: Icon(Icons.person_outline),
    label: 'Account',
  ),
],
      ),
    );
  }

  Widget _buildShop() {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth > 720;
      final columns = constraints.maxWidth > 1000
          ? 4
          : constraints.maxWidth > 600
              ? 3
              : 2;
      return SingleChildScrollView(
        controller: shopScrollController,
        padding: EdgeInsets.symmetric(
            horizontal: wide ? 32 : 18, vertical: 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
  colors: [
    plum,
    Color(0xFF8A6A9B),
    lavender,
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('🎄 Celebrate Beauty This Christmas! ✨',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800)),
                            SizedBox(height: 10),
                            Text(
                              'Celebrate the season with beautiful skincare, luxury perfumes and special Christmas offers!',
                              style: TextStyle(
                                  color: Color(0xFFF8F1FA), height: 1.4),
                            ),
                            SizedBox(height: 14),
                                 Container(
  padding: const EdgeInsets.symmetric(
      horizontal: 12, vertical: 7),
  decoration: BoxDecoration(
    color: const Color(0xFFFFD700),
    borderRadius: BorderRadius.circular(20),
  ),
  child: const Text(
    '🎁 CHRISTMAS SALE • SPECIAL OFFERS',
    style: TextStyle(
      color: Color(0xFF68447D),
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: .5,
    ),
  ),
),
const SizedBox(height: 14),
                            Text('DISCOVER YOUR RITUAL  →',
                                style: TextStyle(
                                    color: plum,
                                    fontSize: 10,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 92,
                        height: 112,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.55),
                          borderRadius: BorderRadius.circular(48),
                        ),
                        child: const Icon(Icons.local_florist,
                            size: 58, color: plum),
                      ),
                    ],
                  ),
                ),
                  const SizedBox(height: 20),

Container(
  margin: const EdgeInsets.only(bottom: 20),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: lavender),
  ),
  child: TextField(
    focusNode: searchFocusNode,
    keyboardType: TextInputType.text,
    onChanged: (value) {
      setState(() {
        searchQuery = value;
      });
    },
    decoration: const InputDecoration(
      hintText: 'Search products...',
      prefixIcon: Icon(Icons.search, color: plum),
      border: InputBorder.none,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
    ),
  ),
),
                const SizedBox(height: 24),
                
const Text(
  'Shop by category',
  style: TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w900,
    color: Color(0xFF40204F),
    letterSpacing: .3,
  ),
),
const SizedBox(height: 15),

Wrap(
  spacing: 10,
  runSpacing: 10,
  children: [
    'All',
    'Serums',
    'Face Creams',
    'Face Scrubs',
    'Face Cleansers',
    'Body Creams',
    'Body Treatments',
    'Body Scrubs',
    'Body Wash',
    'Body Sprays',
    'Roll-ons',
    'Deodorants',
    'Hair Treatments',
    'Hair Creams',
    'Perfumes',
  ].map((category) {
    final active = selectedCategory == category;

    return ChoiceChip(
      label: Text(category),
      selected: active,
      onSelected: (_) {
        setState(() => selectedCategory = category);
      },
      backgroundColor: const Color(0xFFDCCCE5),
      selectedColor: const Color(0xFF40204F),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: active
              ? const Color(0xFF40204F)
              : const Color(0xFFBCA5CC),
          width: 1,
        ),
      ),
      labelStyle: TextStyle(
        color: active
            ? Colors.white
            : const Color(0xFF40204F),
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: .2,
      ),
      showCheckmark: false,
    );
  }).toList(),
),

const SizedBox(height: 22),

                
StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: productStream,
  builder: (context, snapshot) {
    if (snapshot.hasError) {
      return const Text('Could not load products.');
    }

    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }

    final firestoreProducts = snapshot.data!.docs
    .map((doc) => Product.fromFirestore(doc.data(), doc.id))
    .where((p) {
  final matchesCategory = selectedCategory == 'All' ||
      p.category == selectedCategory;

  final matchesSearch = p.name
      .toLowerCase()
      .contains(searchQuery.trim().toLowerCase());

  return matchesCategory && matchesSearch;
}).toList();

return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
  Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Customer favourites',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            Text(
              '${firestoreProducts.length} items',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (firestoreProducts.isEmpty)
          const Center(child: Text('No products available yet.'))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: firestoreProducts.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 14,
              childAspectRatio: wide ? .72 : .62,
            ),
            itemBuilder: (context, index) {
              final product = firestoreProducts[index];
return ProductCard(
  product: product,
  isWishlisted: wishlist.any((item) => item.id == product.id),
  onWishlist: () => toggleWishlist(product),
  onReviews: () => openProductReviews(product),
  onAdd: () => addToCart(product),
  onAddQuantity: (quantity) {
    for (int i = 0; i < quantity; i++) {
      addToCart(product);
    }
  },
);
                
                
              
            },
          ),
      ],
    );
  },
),

                const SizedBox(height: 22),
                const Center(
                  child: Text(
                    'Glow Bright. Bloom Beautifully This Christmas! ✨',
                    style: TextStyle(
                      color: muted,
                      fontStyle: FontStyle.italic,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      );
    });
  }

  @override
void dispose() {
  authSubscription?.cancel();
  searchFocusNode.dispose();
  shopScrollController.dispose();
  super.dispose();
}
 }

class ProductCard extends StatefulWidget {
  final Product product;
  final VoidCallback onAdd;
  final ValueChanged<int> onAddQuantity;
  final bool isWishlisted;
  final VoidCallback onWishlist;
  final VoidCallback onReviews;

  const ProductCard({
    super.key,
    required this.product,
    required this.onAdd,
    required this.onAddQuantity,
    required this.isWishlisted,
    required this.onWishlist,
    required this.onReviews,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int quantity = 1;

  void showProductImage() {
    final product = widget.product;

    if (product.imageUrl.isEmpty) return;

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF302038),
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              child: Image.network(
                product.imageUrl,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Text(
                      'Unable to load product image.',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(
                  Icons.close,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Container(
      decoration: BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFD8C6E3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF68447D).withOpacity(.10),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
      Expanded(
            flex: 4,     
            child: Stack(
     children: [
    GestureDetector(
      onTap: showProductImage,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: lavender,
        child: product.imageUrl.isNotEmpty
            ? Image.network(
                product.imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    product.icon,
                    size: 76,
                    color: const Color(0xFF40204F),
                  );
                },
              )
            : Icon(
                product.icon,
                size: 76,
                color: const Color(0xFF40204F),
              ),
      ),
    ),
    Positioned(
      top: 8,
      right: 8,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: IconButton(
          onPressed: widget.onWishlist,
          icon: Icon(
            widget.isWishlisted
                ? Icons.favorite
                : Icons.favorite_border,
            color: widget.isWishlisted
                ? Colors.red
                : plum,
          ),
        ),
      ),
    ),
  ],
),
),

          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.category.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF80638E),
                      fontSize: 9,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF40204F),
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Expanded(
      child: Text(
        product.price,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color(0xFF68447D),
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      ),
    ),
    TextButton.icon(
      onPressed: widget.onReviews,
      icon: const Icon(
        Icons.star_outline,
        color: Color(0xFFFFB300),
        size: 15,
      ),
      label: const Text(
        'Reviews',
        style: TextStyle(
          color: Color(0xFF68447D),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    ),
  ],
),

                  const Spacer(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: quantity > 1
                            ? () => setState(() => quantity--)
                            : null,
                        icon: const Icon(
                          Icons.remove_circle_outline,
                        ),
                        color: const Color(0xFF68447D),
                        visualDensity: VisualDensity.compact,
                      ),

                      Text(
                        '$quantity',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFF40204F),
                        ),
                      ),

                      IconButton(
                        onPressed: () => setState(() => quantity++),
                        icon: const Icon(
                          Icons.add_circle_outline,
                        ),
                        color: const Color(0xFF68447D),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => widget.onAddQuantity(quantity),
                      style: FilledButton.styleFrom(
                        backgroundColor: plum,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text(
                        'ADD TO BAG',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .7,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CartPage extends StatelessWidget {
  final List<Product> cart;
  final ValueChanged<Product> onRemove;
  final ValueChanged<Product> onAdd;

  const CartPage({
    super.key,
    required this.cart,
    required this.onRemove,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final groupedCart = <String, List<Product>>{};

    for (final product in cart) {
      final key =
          '${product.name}|${product.category}|${product.price}';
      groupedCart.putIfAbsent(key, () => []).add(product);
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Your shopping bag',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your chosen beauty essentials, all in one place.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 18),

        if (cart.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 70),
            child: Column(
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: plum,
                ),
                SizedBox(height: 12),
                Text(
                  'Your bag is waiting for something lovely.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted),
                ),
              ],
            ),
          )
        else ...[
          ...groupedCart.values.map((items) {
            final product = items.first;
            final quantity = items.length;

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: product.color,
                  child: Icon(product.icon, color: plum),
                ),
                title: Text(
                  product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.price),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          onPressed: quantity > 0
                              ? () => onRemove(product)
                              : null,
                          icon: const Icon(
                            Icons.remove_circle_outline,
                          ),
                          color: plum,
                          visualDensity: VisualDensity.compact,
                        ),
                        Text(
                          '$quantity',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                        IconButton(
                          onPressed: () => onAdd(product),
                          icon: const Icon(
                            Icons.add_circle_outline,
                          ),
                          color: plum,
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 18),

          FilledButton(
            onPressed: () {
              final user = FirebaseAuth.instance.currentUser;

              if (user == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Please sign in before checkout.',
                    ),
                  ),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CheckoutPage(cart: cart),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: plum,
              minimumSize: const Size(double.infinity, 52),
            ),
            child: const Text('CONTINUE TO CHECKOUT'),
          ),
        ],
      ],
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLogin = true;
  bool loading = false;

  Future<void> authenticate() async {
  setState(() => loading = true);

  try {
    if (isLogin) {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
    } else {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
    }

    final user = FirebaseAuth.instance.currentUser;

    // Register this device only for the admin account.
    if (!kIsWeb &&
        user?.uid == 'FLw3CYHQ0nRq3JCoczcl8XVpAG03') {
      final token = await FirebaseMessaging.instance.getToken();

      if (token != null) {
        await FirebaseFirestore.instance
            .collection('adminDevices')
            .doc(user!.uid)
            .set({
          'token': token,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isLogin
            ? 'Welcome back to Bloom and Root!'
            : 'Your account has been created!'),
        backgroundColor: plum,
      ),
    );
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Error: ${e.code} - ${e.message ?? 'Authentication failed.'}',
        ),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $e')),
    );
  } finally {
    if (mounted) setState(() => loading = false);
    }
  }

  Future<void> resetPassword() async {
  final email = emailController.text.trim();

  if (email.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please enter your email address first.'),
      ),
    );
    return;
  }

  try {
    await FirebaseAuth.instance.sendPasswordResetEmail(
      email: email,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Password reset link sent! Please check your email.',
        ),
        backgroundColor: plum,
      ),
    );
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: ${e.message ?? e.code}'),
      ),
    );
  }
  }
  
 @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_circle,
                  size: 75, color: plum),
              const SizedBox(height: 14),
              const Text(
                'Welcome to Bloom and Root',
                style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: ink),
              ),
              const SizedBox(height: 8),
              Text(user.email ?? ''),
              const SizedBox(height: 18),

FilledButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MyOrdersPage(),
      ),
    );
  },
  icon: const Icon(Icons.receipt_long),
  label: const Text('MY ORDERS'),
  style: FilledButton.styleFrom(
    backgroundColor: plum,
  ),
),
              
if (user.uid == 'FLw3CYHQ0nRq3JCoczcl8XVpAG03') ...[
  const SizedBox(height: 18),
  FilledButton.icon(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const AdminDashboardPage(),
        ),
      );
    },
    icon: const Icon(Icons.admin_panel_settings),
    label: const Text('ADMIN DASHBOARD'),
    style: FilledButton.styleFrom(
      backgroundColor: plum,
    ),
  ),
],

              const SizedBox(height: 22),
              FilledButton(
       onPressed: () async {
       await FirebaseAuth.instance.signOut();
      if (mounted) {
      setState(() {});
  }
},
                style: FilledButton.styleFrom(
                    backgroundColor: plum),
                child: const Text('SIGN OUT'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const Icon(Icons.local_florist, size: 65, color: plum),
        const SizedBox(height: 12),
        Text(
          isLogin ? 'Welcome back!' : 'Create your account',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: ink),
        ),
        const SizedBox(height: 8),
        const Text(
          'Your beauty journey begins here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 28),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email address',
            prefixIcon: Icon(Icons.email_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.lock_outline),
            border: OutlineInputBorder(),
          ),
        ),
        if (isLogin) ...[
  Align(
    alignment: Alignment.centerRight,
    child: TextButton(
      onPressed: loading ? null : resetPassword,
      child: const Text(
        'Forgot Password?',
        style: TextStyle(
          color: plum,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  ),
],
const SizedBox(height: 12),
        FilledButton(
          onPressed: loading ? null : authenticate,
          style: FilledButton.styleFrom(
            backgroundColor: plum,
            padding: const EdgeInsets.all(15),
          ),
          child: Text(loading
              ? 'PLEASE WAIT...'
              : isLogin ? 'SIGN IN' : 'CREATE ACCOUNT'),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: loading
              ? null
              : () => setState(() => isLogin = !isLogin),
          child: Text(
            isLogin
                ? "Don't have an account? Create one"
                : 'Already have an account? Sign in',
            style: const TextStyle(color: plum),
          ),
        ),
      ],
    );
  }
}


class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BLOOM&ROOT ADMIN',
          style: TextStyle(
            color: plum,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome, Admin!',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Manage your Bloom and Root store.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 25),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: plum,
                ),
                title: const Text('Manage Products'),
                subtitle: const Text('Add, edit and delete products'),
                onTap: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const ProductManagementPage(),
    ),
  );
},
              ),
            ),
            Card(
  child: ListTile(
    leading: const Icon(
      Icons.shopping_bag_outlined,
      color: plum,
    ),
    title: const Text('Manage Orders'),
    subtitle: const Text('View customer orders'),
    trailing: const Icon(Icons.arrow_forward_ios),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ManageOrdersPage(),
        ),
      );
    },
  ),
),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.payments_outlined,
                  color: plum,
                ),
                title: const Text('Payments'),
                subtitle: const Text('Verify bank transfers'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductManagementPage extends StatefulWidget {
  const ProductManagementPage({super.key});

  @override
  State<ProductManagementPage> createState() =>
      _ProductManagementPageState();
}

class _ProductManagementPageState
    extends State<ProductManagementPage> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final categoryController = TextEditingController();
  final imageUrlController = TextEditingController();

  bool loading = false;
  bool uploadingImage = false;
  Uint8List? selectedImageBytes;

Future<void> pickAndUploadImage() async {
  try {
    final picker = ImagePicker();

    final XFile? pickedImage = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedImage == null) return;

    setState(() => uploadingImage = true);

    final bytes = await pickedImage.readAsBytes();
    setState(() {
  selectedImageBytes = bytes;
});

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        'https://api.cloudinary.com/v1_1/lan7gfib/image/upload',
      ),
    );

    request.fields['upload_preset'] = 'bloom_root_upload';
    request.fields['folder'] = 'bloom-and-root-products';

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: pickedImage.name,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      setState(() {
        imageUrlController.text = data['secure_url'];
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product image uploaded successfully!'),
        ),
      );
    } else {
      throw Exception('Image upload failed: ${response.body}');
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image upload error: $e')),
      );
    }
  } finally {
    if (mounted) {
      setState(() => uploadingImage = false);
    }
  }
}

  Future<void> addProduct() async {
    if (nameController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty ||
        categoryController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in the required fields')),
      );
      return;
    }

    final price = double.tryParse(priceController.text.trim());

    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid price')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await FirebaseFirestore.instance.collection('products').add({
        'name': nameController.text.trim(),
        'description': descriptionController.text.trim(),
        'price': price,
        'category': categoryController.text.trim(),
        'imageUrl': imageUrlController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      nameController.clear();
      descriptionController.clear();
      priceController.clear();
      categoryController.clear();
      imageUrlController.clear();
      selectedImageBytes = null;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add product: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
  
Future<void> deleteProduct(String productId) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete Product?'),
      content: const Text(
        'Are you sure you want to delete this product? '
        'This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('CANCEL'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: const Text('DELETE'),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    await FirebaseFirestore.instance
        .collection('products')
        .doc(productId)
        .delete();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product deleted successfully!'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not delete product: $e')),
    );
  }
}

Future<void> editProduct(
  String productId,
  Map<String, dynamic> data,
) async {
  nameController.text = (data['name'] ?? '').toString();
  descriptionController.text =
      (data['description'] ?? '').toString();
  priceController.text = (data['price'] ?? '').toString();
  categoryController.text = (data['category'] ?? '').toString();
  imageUrlController.text = (data['imageUrl'] ?? '').toString();

  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Edit Product'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Product Name',
              ),
            ),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
              ),
            ),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Price',
              ),
            ),
            TextField(
              controller: categoryController,
              decoration: const InputDecoration(
                labelText: 'Category',
              ),
            ),
            TextField(
              controller: imageUrlController,
              decoration: const InputDecoration(
                labelText: 'Image URL',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('CANCEL'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('SAVE CHANGES'),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    final price = double.tryParse(priceController.text.trim());

    if (price == null) {
      throw Exception('Please enter a valid price.');
    }

    await FirebaseFirestore.instance
        .collection('products')
        .doc(productId)
        .update({
      'name': nameController.text.trim(),
      'description': descriptionController.text.trim(),
      'price': price,
      'category': categoryController.text.trim(),
      'imageUrl': imageUrlController.text.trim(),
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product updated successfully!'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not update product: $e')),
    );
  }
}
  
  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    categoryController.dispose();
    imageUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MANAGE PRODUCTS'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add New Product',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: plum,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Product Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Product Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
TextField(
  controller: priceController,
  keyboardType: TextInputType.number,
  decoration: const InputDecoration(
    labelText: 'Price',
    border: OutlineInputBorder(),
  ),
),
            
const SizedBox(height: 14),
OutlinedButton.icon(
  onPressed: uploadingImage ? null : pickAndUploadImage,
  icon: uploadingImage
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : const Icon(Icons.photo_library_outlined),
  label: Text(
    uploadingImage
        ? 'Uploading Image...'
        : 'Choose Image from Gallery',
  ),
  style: OutlinedButton.styleFrom(
    foregroundColor: plum,
    minimumSize: const Size(double.infinity, 52),
  ),
),

if (selectedImageBytes != null) ...[
  const SizedBox(height: 14),
  ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Image.memory(
      selectedImageBytes!,
      height: 190,
      width: double.infinity,
      fit: BoxFit.contain,
    ),
  ),
],

const SizedBox(height: 14),
            DropdownButtonFormField<String>(
  value: categoryController.text.isEmpty
      ? null
      : categoryController.text,
  decoration: const InputDecoration(
    labelText: 'Select Product Category',
    border: OutlineInputBorder(),
  ),
  items: const [
    'face treatment',
    'Serums',
    'Face Creams',
    'Face Scrubs',
    'Face Cleansers',
    'Body Creams',
    'Body Treatments',
    'Body Scrubs',
    'Body Wash',
    'Body Sprays',
    'Roll-ons',
    'Deodorants',
    'Hair Treatments',
    'Hair Creams',
    'Perfumes',
    'stretch mark removal',
  ].map((category) {
    return DropdownMenuItem(
      value: category,
      child: Text(category),
    );
  }).toList(),
  onChanged: (value) {
    if (value != null) {
      categoryController.text = value;
    }
  },
),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: loading ? null : addProduct,
                child: Text(
                  loading ? 'ADDING...' : 'ADD PRODUCT',
                ),
              ),
            ),
            const SizedBox(height: 30),

const Text(
  'Your Products',
  style: TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: plum,
  ),
),

const SizedBox(height: 14),

StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: FirebaseFirestore.instance
      .collection('products')
      .snapshots(),
  builder: (context, snapshot) {
    if (snapshot.hasError) {
      return const Text('Could not load products.');
    }

    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final products = snapshot.data?.docs ?? [];

    if (products.isEmpty) {
      return const Text('No products available.');
    }

    return Column(
      children: products.map((product) {
        final data = product.data();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text(data['name'] ?? 'Unnamed Product'),
            subtitle: Text(
              '₦${data['price'] ?? 0} • ${data['category'] ?? ''}',
            ),
            trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    IconButton(
      icon: const Icon(
        Icons.edit_outlined,
        color: plum,
      ),
      onPressed: () => editProduct(
        product.id,
        data,
      ),
    ),
    IconButton(
      icon: const Icon(
        Icons.delete_outline,
        color: Colors.red,
      ),
      onPressed: () => deleteProduct(product.id),
    ),
  ],
),
          ),
        );
      }).toList(),
    );
  },
),
          ],
        ),
      ),
    );
  }
}
class CheckoutPage extends StatefulWidget {
  final List<Product> cart;

  const CheckoutPage({super.key, required this.cart});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  bool loading = false;
  Uint8List? paymentProofBytes;
  String? paymentProofName;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  double get deliveryFee => 1500;

double get subTotal {
  return widget.cart.fold(0, (total, product) {
    final price = double.tryParse(
      product.price
          .replaceAll('₦', '')
          .replaceAll(',', '')
          .trim(),
    ) ?? 0;

    return total + price;
  });
}

double get orderTotal => subTotal + deliveryFee;

Future<void> pickPaymentProof() async {
  final pickedFile = await ImagePicker().pickImage(
    source: ImageSource.gallery,
  );

  if (pickedFile == null) return;

  final bytes = await pickedFile.readAsBytes();

  if (!mounted) return;

  setState(() {
    paymentProofBytes = bytes;
    paymentProofName = pickedFile.name;
  });
}
  
Future<String?> uploadPaymentProof() async {
  if (paymentProofBytes == null) return null;

  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;

  final token = await user.getIdToken();

  final request = http.MultipartRequest(
    'POST',
    Uri.parse(
      'https://oaycgysjjwruiktizzja.supabase.co/functions/v1/upload-payment-receipt-',
    ),
  );

  request.headers['Authorization'] = 'Bearer $token';

  final fileName = paymentProofName ?? 'receipt.jpg';
final extension = fileName.split('.').last.toLowerCase();

final mediaType = extension == 'png'
    ? MediaType('image', 'png')
    : extension == 'webp'
        ? MediaType('image', 'webp')
        : MediaType('image', 'jpeg');

request.files.add(
  http.MultipartFile.fromBytes(
    'file',
    paymentProofBytes!,
    filename: fileName,
    contentType: mediaType,
  ),
);

  final response = await request.send();
  final responseBody = await response.stream.bytesToString();

  if (response.statusCode != 200) {
    throw Exception('Receipt upload failed: $responseBody');
  }

  final result = jsonDecode(responseBody);
  return result['path']?.toString();
}
  
  Future<void> placeOrder() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) return;

  if (nameController.text.trim().isEmpty ||
      phoneController.text.trim().isEmpty ||
      addressController.text.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please complete all delivery details.'),
      ),
    );
    return;
  }

  if (widget.cart.isEmpty) return;

  setState(() => loading = true);
    if (paymentProofBytes == null) {
  setState(() => loading = false);

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Please upload your payment receipt.'),
    ),
  );
  return;
    }

  try {
    final proofPath = await uploadPaymentProof();

    if (proofPath == null || proofPath.isEmpty) {
      throw Exception('Payment receipt upload failed.');
    }

    
final orderRef = await FirebaseFirestore.instance
    .collection('orders')
    .add({
  'paymentProofPath': proofPath,
  'customerUid': user.uid,
  'customerEmail': user.email ?? '',
  'customerName': nameController.text.trim(),
  'phone': phoneController.text.trim(),
  'address': addressController.text.trim(),

  'items': () {
    final groupedItems = <String, List<Product>>{};

    for (final product in widget.cart) {
      final key =
          '${product.name}|${product.category}|${product.price}';

      groupedItems.putIfAbsent(key, () => []).add(product);
    }

    return groupedItems.values.map((products) {
      final product = products.first;

      return {
        'name': product.name,
        'category': product.category,
        'price': product.price,
        'quantity': products.length,
        'imageUrl': product.imageUrl,
      };
    }).toList();
  }(),

  'total': orderTotal,
  'status': 'Order Placed',
  'paymentStatus': 'Pending',
  'createdAt': FieldValue.serverTimestamp(),
});

// Send notification to admin
try {
  final token = await user.getIdToken();

  final notificationResponse = await http.post(
    Uri.parse(
      'https://oaycgysjjwruiktizzja.supabase.co/functions/v1/send-order-notification',
    ),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'orderId': orderRef.id,
    }),
  );

  if (notificationResponse.statusCode != 200) {
    debugPrint(
      'Notification failed: ${notificationResponse.body}',
    );
  }
} catch (e) {
  debugPrint('Notification error: $e');
}

widget.cart.clear();

    
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your order has been placed successfully!'),
      ),
    );

    Navigator.pop(context, true);
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Order error: $e')),
    );
    } finally {
    if (mounted) {
      setState(() => loading = false);
    }
  }
}

  @override
    Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Delivery Details',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
          const SizedBox(height: 18),

          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),

          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),

          TextField(
            controller: addressController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Delivery Address',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
          const SizedBox(height: 12),

          ...widget.cart.map(
            (product) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(product.name),
              subtitle: Text(product.price),
            ),
          ),

          const Divider(),

Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text('Product Subtotal'),
    Text('₦${subTotal.toStringAsFixed(0)}'),
  ],
),

const SizedBox(height: 10),

Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text('Delivery Fee'),
    Text('₦${deliveryFee.toStringAsFixed(0)}'),
  ],
),

const Divider(),

Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text(
      'Total to Pay',
      style: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.bold,
        color: plum,
      ),
    ),
    Text(
      '₦${orderTotal.toStringAsFixed(0)}',
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.bold,
        color: plum,
      ),
    ),
  ],
),

const SizedBox(height: 25),

          const Text(
            'Bank Transfer Payment',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Bank: OPay'),
                  SizedBox(height: 8),
                  Text(
                    'Account Name: BATHOLOMEW SOPURUCHI ezenwokike',
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Account Number: 611 859 2326',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

OutlinedButton.icon(
  onPressed: pickPaymentProof,
  icon: const Icon(Icons.upload_file),
  label: const Text('UPLOAD PAYMENT RECEIPT'),
  style: OutlinedButton.styleFrom(
    foregroundColor: plum,
    minimumSize: const Size(double.infinity, 50),
  ),
),

if (paymentProofName != null) ...[
  const SizedBox(height: 8),
  Text(
    'Selected receipt: $paymentProofName',
    style: const TextStyle(
      color: plum,
      fontWeight: FontWeight.bold,
    ),
  ),
],

          const SizedBox(height: 14),

          const Text(
            'Transfer the exact order amount to the account above. '
            'Your order will be saved as pending payment for verification.',
            style: TextStyle(color: muted, height: 1.5),
          ),

          const SizedBox(height: 25),

          FilledButton(
  onPressed: loading ? null : placeOrder,
  style: FilledButton.styleFrom(
    backgroundColor: plum,
    minimumSize: const Size(double.infinity, 52),
  ),
  child: Text(
    loading ? 'PLACING ORDER...' : 'PLACE ORDER',
  ),
),
        ],
      ),
    );
  }
}

class ManageOrdersPage extends StatelessWidget {
  const ManageOrdersPage({super.key});
  
Future<String> getPaymentReceiptUrl(String path) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    throw Exception('Please sign in first.');
  }

  final token = await user.getIdToken();

  final response = await http.post(
    Uri.parse(
      'https://oaycgysjjwruiktizzja.supabase.co/functions/v1/get-payment-receipt',
    ),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'path': path}),
  );

  final result = jsonDecode(response.body);

  if (response.statusCode != 200) {
    throw Exception(
      result['error'] ?? 'Could not retrieve receipt.',
    );
  }

  return result['signedUrl'].toString();
}
  
Future<void> updateOrder(
  String orderId,
  String status,
) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    throw Exception('Admin must be signed in.');
  }

  final orderRef = FirebaseFirestore.instance
      .collection('orders')
      .doc(orderId);

  final orderSnapshot = await orderRef.get();
  final orderData = orderSnapshot.data();

  if (orderData == null) {
    throw Exception('Order not found.');
  }

  final updates = <String, dynamic>{
    'status': status,
    'statusUpdatedAt': FieldValue.serverTimestamp(),
  };

  if (status == 'Processing') {
    if ((orderData['paymentProofPath'] ?? '').toString().isEmpty) {
      throw Exception('This order has no payment receipt.');
    }

    updates['paymentStatus'] = 'Confirmed';
    updates['paymentVerifiedAt'] = FieldValue.serverTimestamp();
    updates['paymentVerifiedBy'] = user.uid;
  }

  await orderRef.update(updates);
}
    
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load orders.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text('No customer orders yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index].data();
              final orderId = orders[index].id;
              final items = order['items'] as List? ?? [];

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order['customerName'] ?? 'Customer',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: plum,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Text('Email: ${order['customerEmail'] ?? ''}'),
                      Text('Phone: ${order['phone'] ?? ''}'),
                      Text('Address: ${order['address'] ?? ''}'),

                      const Divider(height: 24),

                      const Text(
                        'Ordered Products',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      
...items.map((item) {
  final product =
      Map<String, dynamic>.from(item as Map);

  final quantity =
      (product['quantity'] as num?)?.toInt() ?? 1;

  final unitPrice = double.tryParse(
        (product['price'] ?? '0')
            .toString()
            .replaceAll('₦', '')
            .replaceAll(',', '')
            .trim(),
      ) ??
      0;

  final itemTotal = unitPrice * quantity;

  return ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(
      product['name'] ?? '',
      style: const TextStyle(
        fontWeight: FontWeight.bold,
      ),
    ),
    subtitle: Text(
      '${product['category'] ?? ''} • Quantity: $quantity',
    ),
    trailing: Text(
      '₦${itemTotal.toStringAsFixed(0)}',
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: plum,
      ),
    ),
  );
}),
                      
                      const Divider(height: 24),

                      Text(
                        'Total: ₦${order['total'] ?? 0}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: plum,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Payment: ${order['paymentStatus'] ?? 'Pending'}',
                      ),

                      Text(
                        'Order Status: ${order['status'] ?? 'Pending Payment'}',
                      ),
                      
if (order['paymentProofPath'] != null) ...[
  const SizedBox(height: 10),

  TextButton.icon(
    icon: const Icon(Icons.receipt_long, color: plum),
    label: const Text('VIEW PAYMENT RECEIPT'),
    onPressed: () async {
      try {
        final url = await getPaymentReceiptUrl(
          order['paymentProofPath'].toString(),
        );

        if (!context.mounted) return;

        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Payment Receipt'),
            content: InteractiveViewer(
              child: Image.network(
                url,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return const Text('Could not display receipt.');
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('CLOSE'),
              ),
            ],
          ),
        );
      } catch (e) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt error: $e')),
        );
      }
    },
  ),
],
                      

                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerRight,
                        child: PopupMenuButton<String>(
                          onSelected: (status) async {
                            try {
                              await updateOrder(orderId, status);

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Order updated successfully.'),
                                ),
                              );
                            } catch (e) {
                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Update failed: $e'),
                                ),
                              );
                            }
                          },
                          
itemBuilder: (context) => const [
  PopupMenuItem(
    value: 'Order Placed',
    child: Text('Order Placed'),
  ),
  PopupMenuItem(
    value: 'Processing',
    child: Text('Confirm Payment / Process'),
  ),
  PopupMenuItem(
    value: 'Shipped',
    child: Text('Mark as Shipped'),
  ),
  PopupMenuItem(
    value: 'Delivered',
    child: Text('Mark as Delivered'),
  ),
  PopupMenuItem(
    value: 'Cancelled',
    child: Text('Cancel Order'),
  ),
],

                          child: const Chip(
                            label: Text('UPDATE ORDER STATUS'),
                            avatar: Icon(Icons.edit_outlined),
                          ),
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
    );
  }
}

class MyOrdersPage extends StatelessWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in to view your orders.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('customerUid', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load your orders.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text('You have not placed any orders yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index].data();
              final items = order['items'] as List? ?? [];

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ORDER DETAILS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: plum,
                        ),
                      ),
                      const SizedBox(height: 12),

                      
...items.map((item) {
  final product =
      Map<String, dynamic>.from(item as Map);

  final quantity = (product['quantity'] as num?)?.toInt() ?? 1;

  final unitPrice = double.tryParse(
        (product['price'] ?? '0')
            .toString()
            .replaceAll('₦', '')
            .replaceAll(',', '')
            .trim(),
      ) ??
      0;

  final itemTotal = unitPrice * quantity;

  return ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(
      product['name'] ?? '',
      style: const TextStyle(
        fontWeight: FontWeight.bold,
      ),
    ),
    subtitle: Text(
      '${product['category'] ?? ''} • Quantity: $quantity',
    ),
    trailing: Text(
      '₦${itemTotal.toStringAsFixed(0)}',
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: plum,
      ),
    ),
  );
}),


                      const Divider(),

                      Text(
                        'Total: ₦${order['total'] ?? 0}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: plum,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        'Payment Status: ${order['paymentStatus'] ?? 'Pending'}',
                      ),

                      const SizedBox(height: 6),

                      
Text(
  'Order Status: ${order['status'] ?? 'Order Placed'}',
  style: const TextStyle(
    fontWeight: FontWeight.bold,
    color: plum,
  ),
),

const SizedBox(height: 16),

const Text(
  'TRACK YOUR ORDER',
  style: TextStyle(
    fontWeight: FontWeight.bold,
    color: plum,
    fontSize: 14,
  ),
),

const SizedBox(height: 12),

Builder(
  builder: (context) {
    final stages = [
      'Order Placed',
      'Payment Confirmed',
      'Processing',
      'Shipped',
      'Delivered',
    ];

    final status = order['status']?.toString() ?? 'Order Placed';

if (status == 'Cancelled') {
  return const Text(
    'This order has been cancelled.',
    style: TextStyle(
      color: Colors.red,
      fontWeight: FontWeight.bold,
    ),
  );
}

int currentStage = stages.indexOf(status);

if (currentStage == -1) {
  currentStage = 0;
}

    return Column(
      children: List.generate(stages.length, (i) {
        final completed = i <= currentStage;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(
                  completed
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: completed ? plum : Colors.grey,
                  size: 22,
                ),
                if (i != stages.length - 1)
                  Container(
                    width: 2,
                    height: 30,
                    color: completed ? plum : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                stages[i],
                style: TextStyle(
                  fontWeight: completed
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: completed ? plum : Colors.grey,
                ),
              ),
            ),
          ],
        );
      }),
    );
  },
),

const SizedBox(height: 8),


                      Text(
                        'Delivery Address: ${order['address'] ?? ''}',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ProductReviewsPage extends StatefulWidget {
  final Product product;

  const ProductReviewsPage({
    super.key,
    required this.product,
  });

  @override
  State<ProductReviewsPage> createState() =>
      _ProductReviewsPageState();
}

class _ProductReviewsPageState
    extends State<ProductReviewsPage> {
  int selectedRating = 5;

  final TextEditingController nameController =
      TextEditingController();

  final TextEditingController commentController =
      TextEditingController();

  bool isSubmitting = false;

  @override
  void dispose() {
    nameController.dispose();
    commentController.dispose();
    super.dispose();
  }
    
  double calculateAverage(List<ProductReview> reviews) {
    if (reviews.isEmpty) return 0;

    final total = reviews.fold<int>(
      0,
      (sum, review) => sum + review.rating,
    );

    return total / reviews.length;
  }

Widget buildStars({
  required int rating,
  double size = 25,
}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (index) {
      return Icon(
        index < rating
            ? Icons.star
            : Icons.star_border,
        color: const Color(0xFFFFB300),
        size: size,
      );
    }),
  );
}

Future<void> submitReview() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please sign in to submit a review.'),
      ),
    );
    return;
  }

  final name = nameController.text.trim();
  final comment = commentController.text.trim();

  if (name.isEmpty || comment.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please enter your name and review.'),
      ),
    );
    return;
  }

  setState(() => isSubmitting = true);

  try {
    await FirebaseFirestore.instance
        .collection('products')
        .doc(widget.product.id)
        .collection('reviews')
        .add({
      'customerUid': user.uid,
      'customerName': name,
      'comment': comment,
      'rating': selectedRating,
      'date': FieldValue.serverTimestamp(),
    });

    nameController.clear();
    commentController.clear();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Review submitted successfully!'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not submit review. Please try again.'),
      ),
    );
  } finally {
    if (mounted) {
      setState(() => isSubmitting = false);
    }
  }
}
@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: cream,
    appBar: AppBar(
      title: const Text('Product Reviews'),
      backgroundColor: cream,
      foregroundColor: plum,
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(widget.product.id)
          .collection('reviews')
          .orderBy('date', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Could not load reviews.'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final reviews = snapshot.data!.docs
            .map((doc) => ProductReview.fromFirestore(
                  doc.data(),
                  doc.id,
                ))
            .toList();

        final average = calculateAverage(reviews);

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              widget.product.name,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF40204F),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                buildStars(
                  rating: average.round(),
                  size: 25,
                ),
                const SizedBox(width: 8),
                Text(
                  '${average.toStringAsFixed(1)} / 5',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            Text('${reviews.length} customer reviews'),

            const Divider(height: 30),

            const Text(
              'Write a Review',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF40204F),
              ),
            ),

            const SizedBox(height: 10),

            const Text('Select your rating'),

            Row(
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () {
                    setState(() {
                      selectedRating = index + 1;
                    });
                  },
                  icon: Icon(
                    index < selectedRating
                        ? Icons.star
                        : Icons.star_border,
                    color: const Color(0xFFFFB300),
                    size: 30,
                  ),
                );
              }),
            ),

            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Your name',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: commentController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Write your review',
                alignLabelWithHint: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isSubmitting ? null : submitReview,
                style: FilledButton.styleFrom(
                  backgroundColor: plum,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: isSubmitting
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      )
                    : const Text('SUBMIT REVIEW'),
              ),
            ),

            const Divider(height: 35),

            const Text(
              'Customer Reviews',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF40204F),
              ),
            ),

            const SizedBox(height: 12),

            if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('No reviews yet. Be the first!'),
                ),
              ),

            ...reviews.map((review) {
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.customerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF40204F),
                        ),
                      ),

                      const SizedBox(height: 5),

                      buildStars(
                        rating: review.rating,
                        size: 19,
                      ),

                      const SizedBox(height: 8),

                      Text(review.comment),

                      const SizedBox(height: 6),

                      Text(
                        '${review.date.day}/${review.date.month}/${review.date.year}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    ),
  );
}
}
