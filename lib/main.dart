import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart';

/// القيم دي بتتغيّر وقت التوليد من إعدادات المنشئ، وملف assets/config.json
/// هو المصدر الأساسي وقت التشغيل (المنتجات والألوان).
const String kFallbackAppName = "متجر تكنو التجريبي";
const String kFallbackTagline = "نسخة تجريبية من تكنو بيلدر";
const String kVersion = "1.0.0";
const String kDeveloper = "Techno Developer";
const String kContactEmail = "tikno.pi.pi@gmail.com";
const Color kFallbackPrimary = Color(0xFF0F766E);
const Color kFallbackSecondary = Color(0xFFF59E0B);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppConfig config = await AppConfig.load();
  runApp(StoreApp(config: config));
}

/* ------------------------------- models ------------------------------- */

class Product {
  final String id;
  final String name;
  final String desc;
  final double price;
  final Color color;
  final String image;

  const Product({
    required this.id,
    required this.name,
    required this.desc,
    required this.price,
    required this.color,
    required this.image,
  });

  factory Product.fromJson(Map<String, dynamic> j) {
    return Product(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? 'منتج').toString(),
      desc: (j['desc'] ?? '').toString(),
      price: _toDouble(j['price']),
      color: parseColor(j['color'], kFallbackPrimary),
      image: (j['image'] ?? '').toString(),
    );
  }
}

class OrderLine {
  final String name;
  final double price;
  final int qty;

  const OrderLine(this.name, this.price, this.qty);

  double get total => price * qty;
}

class Order {
  final String id;
  final List<OrderLine> lines;
  final double total;
  final DateTime at;

  const Order({
    required this.id,
    required this.lines,
    required this.total,
    required this.at,
  });

  int get count => lines.fold<int>(0, (sum, l) => sum + l.qty);
}

class AppConfig {
  final String appName;
  final String tagline;
  final String currency;
  final String developer;
  final String contactEmail;
  final String version;
  final Color primary;
  final Color secondary;
  final List<Product> products;

  const AppConfig({
    required this.appName,
    required this.tagline,
    required this.currency,
    required this.developer,
    required this.contactEmail,
    required this.version,
    required this.primary,
    required this.secondary,
    required this.products,
  });

  static Future<AppConfig> load() async {
    Map<String, dynamic> j = <String, dynamic>{};
    try {
      final String raw = await rootBundle.loadString('assets/config.json');
      final dynamic decoded = json.decode(raw);
      if (decoded is Map<String, dynamic>) {
        j = decoded;
      }
    } catch (_) {
      j = <String, dynamic>{};
    }

    final List<Product> items = <Product>[];
    final dynamic rawProducts = j['products'];
    if (rawProducts is List) {
      for (final dynamic item in rawProducts) {
        if (item is Map<String, dynamic>) {
          items.add(Product.fromJson(item));
        }
      }
    }

    return AppConfig(
      appName: _text(j['appName'], kFallbackAppName),
      tagline: _text(j['tagline'], kFallbackTagline),
      currency: _text(j['currency'], 'ج.م'),
      developer: _text(j['developer'], kDeveloper),
      contactEmail: _text(j['contactEmail'], kContactEmail),
      version: _text(j['version'], kVersion),
      primary: parseColor(j['primaryColor'], kFallbackPrimary),
      secondary: parseColor(j['secondaryColor'], kFallbackSecondary),
      products: items,
    );
  }
}

/* ------------------------------- helpers ------------------------------ */

String _text(dynamic v, String fallback) {
  final String s = (v ?? '').toString().trim();
  return s.isEmpty ? fallback : s;
}

double _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse((v ?? '').toString()) ?? 0;
}

Color parseColor(dynamic v, Color fallback) {
  String s = (v ?? '').toString().trim().replaceAll('#', '');
  if (s.length == 6) s = 'FF$s';
  final int? value = int.tryParse(s, radix: 16);
  if (value == null) return fallback;
  return Color(value);
}

String money(double v, String currency) {
  final bool whole = v == v.roundToDouble();
  final String body = whole ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  return '$body $currency';
}

String two(int v) => v < 10 ? '0$v' : '$v';

String stamp(DateTime d) =>
    '${two(d.day)}/${two(d.month)}/${d.year} - ${two(d.hour)}:${two(d.minute)}';

/* -------------------------------- app -------------------------------- */

class StoreApp extends StatefulWidget {
  final AppConfig config;

  const StoreApp({super.key, required this.config});

  @override
  State<StoreApp> createState() => _StoreAppState();
}

class _StoreAppState extends State<StoreApp> {
  final Map<String, int> _cart = <String, int>{};
  final List<Order> _orders = <Order>[];
  int _tab = 0;
  int _orderSeq = 1000;

  AppConfig get config => widget.config;

  double get _total {
    double sum = 0;
    _cart.forEach((String id, int qty) {
      final Product? p = _find(id);
      if (p != null) sum += p.price * qty;
    });
    return sum;
  }

  int get _count => _cart.values.fold<int>(0, (a, b) => a + b);

  Product? _find(String id) {
    for (final Product p in config.products) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _add(Product p) {
    setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
    _toast('اتضاف للسلة: ${p.name}');
  }

  void _bump(String id, int delta) {
    setState(() {
      final int next = (_cart[id] ?? 0) + delta;
      if (next <= 0) {
        _cart.remove(id);
      } else {
        _cart[id] = next;
      }
    });
  }

  void _checkout() {
    if (_cart.isEmpty) return;
    final List<OrderLine> lines = <OrderLine>[];
    _cart.forEach((String id, int qty) {
      final Product? p = _find(id);
      if (p != null) lines.add(OrderLine(p.name, p.price, qty));
    });
    setState(() {
      _orderSeq += 1;
      _orders.insert(
        0,
        Order(
          id: '#$_orderSeq',
          lines: lines,
          total: _total,
          at: DateTime.now(),
        ),
      );
      _cart.clear();
      _tab = 2;
    });
    _toast('تم تسجيل الطلب');
  }

  void _toast(String text) {
    final ScaffoldMessengerState? m = _messengerKey.currentState;
    if (m == null) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: config.primary)
          .copyWith(secondary: config.secondary),
      scaffoldBackgroundColor: const Color(0xFFF7F8FB),
      appBarTheme: AppBarTheme(
        backgroundColor: config.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
    );

    return MaterialApp(
      title: config.appName,
      debugShowCheckedModeBanner: false,
      theme: theme,
      scaffoldMessengerKey: _messengerKey,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: IndexedStack(
            index: _tab,
            children: <Widget>[
              _home(),
              _cartScreen(),
              _ordersScreen(),
              _settingsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (int i) => setState(() => _tab = i),
            destinations: <NavigationDestination>[
              const NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'الرئيسية',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: _count > 0,
                  label: Text('$_count'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                selectedIcon: const Icon(Icons.shopping_cart),
                label: 'السلة',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'طلباتي',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'الإعدادات',
              ),
            ],
          ),
        ),
      ),
    );
  }

  /* ------------------------------ screens ----------------------------- */

  Widget _home() {
    return CustomScrollView(
      slivers: <Widget>[
        SliverAppBar(
          pinned: true,
          expandedHeight: 132,
          backgroundColor: config.primary,
          foregroundColor: Colors.white,
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsetsDirectional.only(start: 56, bottom: 14),
            title: Text(
              config.appName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: <Color>[config.primary, config.secondary],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        config.tagline.isEmpty ? 'أهلاً بيك' : config.tagline,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (config.products.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'مفيش منتجات في التطبيق ده لسه.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int i) => _productCard(config.products[i]),
                childCount: config.products.length,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }

  Widget _productCard(Product p) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x140F172A), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: p.image.isEmpty
                  ? Container(
                      color: p.color.withOpacity(0.14),
                      alignment: Alignment.center,
                      child: Icon(Icons.shopping_bag_outlined, color: p.color, size: 30),
                    )
                  : Image.asset(
                      p.image,
                      fit: BoxFit.cover,
                      errorBuilder: (BuildContext c, Object e, StackTrace? s) => Container(
                        color: p.color.withOpacity(0.14),
                        alignment: Alignment.center,
                        child: Icon(Icons.shopping_bag_outlined, color: p.color, size: 30),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            p.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            money(p.price, config.currency),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: config.primary,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 32,
            child: FilledButton(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: config.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _add(p),
              child: const Text('أضف للسلة', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartScreen() {
    if (_cart.isEmpty) {
      return _emptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'السلة فاضية',
        body: 'اختار منتج من الرئيسية وهوظهر هنا.',
      );
    }
    final List<Widget> rows = <Widget>[];
    _cart.forEach((String id, int qty) {
      final Product? p = _find(id);
      if (p == null) return;
      rows.add(
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      money(p.price, config.currency),
                      style: TextStyle(fontSize: 12, color: config.primary),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _bump(id, -1),
                icon: const Icon(Icons.remove_circle_outline, size: 20),
              ),
              Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
              IconButton(
                onPressed: () => _bump(id, 1),
                icon: const Icon(Icons.add_circle_outline, size: 20),
              ),
            ],
          ),
        ),
      );
    });

    return SafeArea(
      child: Column(
        children: <Widget>[
          AppBar(
            title: const Text('السلة'),
            automaticallyImplyLeading: false,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: rows,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            color: Colors.white,
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      money(_total, config.currency),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: config.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: config.primary),
                    onPressed: _checkout,
                    child: const Text('تأكيد الطلب'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ordersScreen() {
    if (_orders.isEmpty) {
      return _emptyState(
        icon: Icons.receipt_long_outlined,
        title: 'مفيش طلبات',
        body: 'لما تأكد طلب، رقمه وإجماليه هيظهروا هنا.',
      );
    }
    return SafeArea(
      child: Column(
        children: <Widget>[
          AppBar(title: const Text('طلباتي'), automaticallyImplyLeading: false),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _orders.length,
              itemBuilder: (BuildContext context, int i) {
                final Order o = _orders[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text('طلب ${o.id}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                            money(o.total, config.currency),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: config.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${o.count} قطعة - ${stamp(o.at)}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        o.lines.map((OrderLine l) => '${l.name} ×${l.qty}').join(' • '),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsScreen() {
    return SafeArea(
      child: Column(
        children: <Widget>[
          AppBar(title: const Text('الإعدادات'), automaticallyImplyLeading: false),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: <Widget>[
                _tile(Icons.info_outline, 'اسم التطبيق', config.appName),
                _tile(Icons.tag, 'الإصدار', config.version),
                _tile(Icons.attach_money, 'العملة', config.currency),
                _tile(Icons.mail_outline, 'البريد', config.contactEmail),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        config.developer,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        config.contactEmail,
                        style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'تطبيق مبني بـ Flutter من تكنو بيلدر',
                        style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: config.primary, size: 20),
        title: Text(title, style: const TextStyle(fontSize: 13)),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 46, color: const Color(0xFF94A3B8)),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
