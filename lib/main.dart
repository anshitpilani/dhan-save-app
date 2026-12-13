import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const DhanSaveApp());

class DhanSaveApp extends StatelessWidget {
  const DhanSaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dhan Save App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class StoreOffer {
  final String storeName;
  final int price;
  final double baseCommission;
  final String affiliateUrl;
  final List<String> variants;

  StoreOffer({
    required this.storeName,
    required this.price,
    required this.baseCommission,
    required this.affiliateUrl,
    required this.variants,
  });
}

class ProductItem {
  final String name;
  final String specs;
  final List<StoreOffer> offers;

  ProductItem({required this.name, required this.specs, required this.offers});
}

enum CashbackStatus { pending, confirmed, paid }

class CashbackEntry {
  final String productName;
  final String storeName;
  final double amount;
  CashbackStatus status;
  String? userUpiQrData;

  CashbackEntry({
    required this.productName,
    required this.storeName,
    required this.amount,
    this.status = CashbackStatus.pending,
    this.userUpiQrData,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';
  double _userSharePercent = 50.0;

  final List<ProductItem> _catalog = [
    ProductItem(
      name: 'Vivo T5x 5G',
      specs: '6.72" FHD+ • 50MP Camera • 6000mAh Battery',
      offers: [
        StoreOffer(
          storeName: 'Reliance Digital',
          price: 19000,
          baseCommission: 800,
          affiliateUrl: 'https://www.reliancedigital.in',
          variants: ['6GB / 128GB - Green', '8GB / 128GB - Black'],
        ),
        StoreOffer(
          storeName: 'Flipkart',
          price: 21000,
          baseCommission: 900,
          affiliateUrl: 'https://www.flipkart.com',
          variants: ['6GB / 128GB - Green', '8GB / 256GB - Blue'],
        ),
        StoreOffer(
          storeName: 'Amazon',
          price: 21500,
          baseCommission: 850,
          affiliateUrl: 'https://www.amazon.in',
          variants: ['8GB / 128GB - Black', '8GB / 256GB - Blue'],
        ),
      ],
    ),
  ];

  final List<CashbackEntry> _history = [];

  void _addCashbackRecord(ProductItem product, StoreOffer offer, double userCashback) {
    setState(() {
      _history.insert(
        0,
        CashbackEntry(
          productName: product.name,
          storeName: offer.storeName,
          amount: userCashback,
          status: CashbackStatus.pending,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _catalog
        .where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dhan Save App', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Cashback History',
            icon: const Icon(Icons.account_balance_wallet),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CashbackHistoryScreen(
                    history: _history,
                    onUpdate: () => setState(() {}),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Owner Settings',
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OwnerAdminScreen(
                    currentPercent: _userSharePercent,
                    history: _history,
                    onPercentChanged: (val) => setState(() => _userSharePercent = val),
                    onUpdate: () => setState(() {}),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Search product (e.g. Vivo T5x)...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final product = filtered[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(product.specs, style: TextStyle(color: Colors.grey[700])),
                          const Divider(height: 20),
                          ...product.offers.map((offer) {
                            final cashback =
                                (offer.baseCommission * (_userSharePercent / 100)).roundToDouble();
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('${offer.storeName} — ₹${offer.price}'),
                              subtitle: Text('Cashback: ₹${cashback.toInt()}',
                                  style: const TextStyle(
                                      color: Colors.teal, fontWeight: FontWeight.w600)),
                              trailing: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetailScreen(
                                        product: product,
                                        offer: offer,
                                        cashbackAmount: cashback,
                                        onBuyConfirmed: () =>
                                            _addCashbackRecord(product, offer, cashback),
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('View'),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductDetailScreen extends StatefulWidget {
  final ProductItem product;
  final StoreOffer offer;
  final double cashbackAmount;
  final VoidCallback onBuyConfirmed;

  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.offer,
    required this.cashbackAmount,
    required this.onBuyConfirmed,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late String _selectedVariant;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.offer.variants.first;
  }

  Future<void> _launchAffiliateAndTrack() async {
    widget.onBuyConfirmed();
    final uri = Uri.parse(widget.offer.affiliateUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Redirecting to store... Cashback added to Pending.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.product.name)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.smartphone, size: 80, color: Colors.teal),
            ),
            const SizedBox(height: 16),
            Text('${widget.product.name} (${widget.offer.storeName})',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Price: ₹${widget.offer.price}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 6),
            Text('You Earn Cashback: ₹${widget.cashbackAmount.toInt()}',
                style: const TextStyle(
                    fontSize: 16, color: Colors.teal, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Select Color / RAM / Storage:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedVariant,
              items: widget.offer.variants
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedVariant = val!),
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _launchAffiliateAndTrack,
                child: const Text('BUY NOW', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CashbackHistoryScreen extends StatelessWidget {
  final List<CashbackEntry> history;
  final VoidCallback onUpdate;

  const CashbackHistoryScreen({super.key, required this.history, required this.onUpdate});

  void _submitQrDialog(BuildContext context, CashbackEntry item) {
    final controller = TextEditingController(text: item.userUpiQrData ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Send UPI ID / QR Details'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter UPI ID or QR link for payout',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              item.userUpiQrData = controller.text.trim();
              onUpdate();
              Navigator.pop(context);
            },
            child: const Text('Send to Owner'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cashback History')),
      body: history.isEmpty
          ? const Center(child: Text('No cashback entries yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];
                return Card(
                  child: ListTile(
                    title: Text('${item.productName} (${item.storeName})'),
                    subtitle: Text(
                      'Cashback: ₹${item.amount.toInt()} • Status: ${item.status.name.toUpperCase()}'
                      '${item.userUpiQrData != null ? '\nUPI/QR: ${item.userUpiQrData}' : ''}',
                    ),
                    trailing: item.status == CashbackStatus.confirmed
                        ? ElevatedButton(
                            onPressed: () => _submitQrDialog(context, item),
                            child: const Text('Send UPI QR'),
                          )
                        : null,
                  ),
                );
              },
            ),
    );
  }
}

class OwnerAdminScreen extends StatefulWidget {
  final double currentPercent;
  final List<CashbackEntry> history;
  final ValueChanged<double> onPercentChanged;
  final VoidCallback onUpdate;

  const OwnerAdminScreen({
    super.key,
    required this.currentPercent,
    required this.history,
    required this.onPercentChanged,
    required this.onUpdate,
  });

  @override
  State<OwnerAdminScreen> createState() => _OwnerAdminScreenState();
}

class _OwnerAdminScreenState extends State<OwnerAdminScreen> {
  late double _percent;

  @override
  void initState() {
    super.initState();
    _percent = widget.currentPercent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Admin Panel')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('User Cashback Share: ${_percent.toInt()}%',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Slider(
              value: _percent,
              min: 10,
              max: 90,
              divisions: 8,
              label: '${_percent.toInt()}%',
              onChanged: (val) {
                setState(() => _percent = val);
                widget.onPercentChanged(val);
              },
            ),
            const Divider(height: 24),
            const Text('Manage User Cashback Statuses:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: widget.history.length,
                itemBuilder: (context, index) {
                  final item = widget.history[index];
                  return Card(
                    child: ListTile(
                      title: Text('${item.productName} — ₹${item.amount.toInt()}'),
                      subtitle: Text(
                          'Status: ${item.status.name.toUpperCase()} | QR: ${item.userUpiQrData ?? "Not sent"}'),
                      trailing: PopupMenuButton<CashbackStatus>(
                        onSelected: (status) {
                          setState(() => item.status = status);
                          widget.onUpdate();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: CashbackStatus.pending, child: Text('Mark Pending')),
                          PopupMenuItem(
                              value: CashbackStatus.confirmed, child: Text('Mark Confirmed')),
                          PopupMenuItem(value: CashbackStatus.paid, child: Text('Mark Paid')),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
