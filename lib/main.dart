
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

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
  final String category;
  final String description;
  final String price;
  final IconData icon;
  final Color color;

  const Product(this.name, this.category, this.description, this.price,
      this.icon, this.color);
}

const products = <Product>[
  Product('Velvet Glow Serum', 'Skincare',
      'A lightweight daily serum for a fresh, dewy-looking finish.',
      '₦12,500', Icons.water_drop_outlined, Color(0xFFE9DDEB)),
  Product('Botanical Face Cream', 'Skincare',
      'A rich-feeling moisturiser for your everyday skincare routine.',
      '₦9,800', Icons.spa_outlined, Color(0xFFE8E5D7)),
  Product('Petal Mist Perfume', 'Perfumes',
      'A soft floral-inspired fragrance for everyday moments.',
      '₦18,000', Icons.local_florist_outlined, Color(0xFFF0DDE7)),
  Product('Amber Bloom Eau de Parfum', 'Perfumes',
      'A warm, elegant fragrance with a memorable presence.',
      '₦25,000', Icons.auto_awesome_outlined, Color(0xFFEDE0D1)),
  Product('Gentle Cloud Cleanser', 'Skincare',
      'A gentle-feeling cleanser to begin your daily routine.',
      '₦7,500', Icons.bubble_chart_outlined, Color(0xFFDDE8E5)),
  Product('Rosewood Body Mist', 'Perfumes',
      'A light fragrance mist for a little everyday refresh.',
      '₦11,000', Icons.spa, Color(0xFFEADFEA)),
];

class StoreHomePage extends StatefulWidget {
  const StoreHomePage({super.key});

  @override
  State<StoreHomePage> createState() => _StoreHomePageState();
}

class _StoreHomePageState extends State<StoreHomePage> {
  int selectedTab = 0;
  String selectedCategory = 'All';
  final List<Product> cart = [];

  List<Product> get visibleProducts => products.where((p) {
        return selectedCategory == 'All' || p.category == selectedCategory;
      }).toList();

  void addToCart(Product product) {
    setState(() => cart.add(product));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} added to your bag'),
        backgroundColor: plum,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    color: plum)),
            Text('SKINCARE  •  PERFUMES',
                style: TextStyle(
                    fontSize: 9,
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
      body: selectedTab == 1
          ? CartPage(cart: cart, onRemove: (p) => setState(() => cart.remove(p)))
          : selectedTab == 2
              ? const AccountPage()
              : _buildShop(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (value) => setState(() => selectedTab = value),
        backgroundColor: Colors.white,
        indicatorColor: lavender,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'Shop'),
          NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined), label: 'Bag'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Account'),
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
                      colors: [Color(0xFFE9DDEE), Color(0xFFF8F0F3)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('A little beauty,\\na little nature.',
                                style: TextStyle(
                                    color: ink,
                                    fontSize: 25,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800)),
                            SizedBox(height: 10),
                            Text(
                              'Thoughtful skincare and beautiful scents for your everyday ritual.',
                              style: TextStyle(
                                  color: Color(0xFF65596A), height: 1.4),
                            ),
                            SizedBox(height: 14),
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
                const SizedBox(height: 24),
                const Text('Shop by category',
                    style: TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800, color: ink)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 9,
                  runSpacing: 8,
                  children: ['All', 'Skincare', 'Perfumes'].map((category) {
                    final active = selectedCategory == category;
                    return ChoiceChip(
                      label: Text(category),
                      selected: active,
                      onSelected: (_) =>
                          setState(() => selectedCategory = category),
                      selectedColor: lavender,
                      labelStyle: TextStyle(
                          color: active ? plum : muted,
                          fontWeight: FontWeight.w700),
                      side: BorderSide(
                          color: active ? plum.withOpacity(.25) : Colors.black12),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Customer favourites',
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                    Text('${visibleProducts.length} items',
                        style: const TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visibleProducts.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: wide ? .78 : .68,
                  ),
                  itemBuilder: (context, index) {
                    final product = visibleProducts[index];
                    return ProductCard(
                        product: product, onAdd: () => addToCart(product));
                  },
                ),
                const SizedBox(height: 22),
                const Center(
                  child: Text('Bloom naturally. Glow beautifully.',
                      style: TextStyle(
                          color: muted,
                          fontStyle: FontStyle.italic,
                          fontSize: 13)),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  const ProductCard({super.key, required this.product, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE7EF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              color: product.color,
              child: Icon(product.icon, size: 62, color: plum.withOpacity(.8)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.category.toUpperCase(),
                    style: const TextStyle(
                        color: muted,
                        fontSize: 9,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text(product.price,
                    style: const TextStyle(
                        color: plum,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onAdd,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: plum,
                      side: const BorderSide(color: Color(0xFFD8C6E1)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('ADD TO BAG',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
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
  const CartPage({super.key, required this.cart, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Your shopping bag',
            style: TextStyle(
                fontSize: 23, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 6),
        const Text('Your chosen beauty essentials, all in one place.',
            style: TextStyle(color: muted)),
        const SizedBox(height: 18),
        if (cart.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 70),
            child: Column(
              children: [
                Icon(Icons.shopping_bag_outlined, size: 64, color: plum),
                SizedBox(height: 12),
                Text('Your bag is waiting for something lovely.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted)),
              ],
            ),
          )
        else ...[
          ...cart.map((p) => Card(
                color: Colors.white,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: p.color,
                    child: Icon(p.icon, color: plum),
                  ),
                  title: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(p.price),
                  trailing: IconButton(
                    onPressed: () => onRemove(p),
                    icon: const Icon(Icons.close),
                  ),
                ),
              )),
          const SizedBox(height: 18),
          const Text(
            'Checkout and bank transfer will be connected in a later step.',
            style: TextStyle(color: muted, height: 1.4),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Checkout will be enabled after setup.')),
            ),
            style: FilledButton.styleFrom(backgroundColor: plum),
            child: const Text('CONTINUE TO CHECKOUT'),
          ),
        ],
      ],
    );
  }
}

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: const [
        Text('Your account',
            style: TextStyle(
                fontSize: 23, fontWeight: FontWeight.w800, color: ink)),
        SizedBox(height: 8),
        Text('Sign-in, order history and delivery details will be added here.',
            style: TextStyle(color: muted, height: 1.5)),
        SizedBox(height: 22),
        ListTile(
          leading: Icon(Icons.receipt_long_outlined, color: plum),
          title: Text('My orders'),
          subtitle: Text('View and track your purchases'),
        ),
        Divider(),
        ListTile(
          leading: Icon(Icons.location_on_outlined, color: plum),
          title: Text('Delivery addresses'),
          subtitle: Text('Manage your delivery details'),
        ),
        Divider(),
        ListTile(
          leading: Icon(Icons.support_agent_outlined, color: plum),
          title: Text('Customer support'),
          subtitle: Text('We are here to help'),
        ),
      ],
    );
  }
}
