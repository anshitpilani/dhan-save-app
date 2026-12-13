import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const DhanSaveApp());
}

class DhanSaveApp extends StatelessWidget {
  const DhanSaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dhan Save',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00897B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
      ),
      home: const DhanSaveHome(),
    );
  }
}

class DhanSaveHome extends StatefulWidget {
  const DhanSaveHome({super.key});

  @override
  State<DhanSaveHome> createState() => _DhanSaveHomeState();
}

class _DhanSaveHomeState extends State<DhanSaveHome> {
  int _tabIndex = 0;

  // Product: 85x
  String _selectedVariant = 'Standard 85x';
  String _selectedStore = 'Amazon';

  // Owner affiliate cashback % and Customer share % of owner cashback
  double _ownerCashbackPercent = 12.0;
  double _customerSharePercent = 60.0;

  // Two-step Buy Now state
  bool _cashbackRevealed = false;
  double _shownOwnerCashback = 0.0;
  double _shownCustomerCashback = 0.0;

  final Map<String, double> _variantBasePrice = {
    'Standard 85x': 1499.0,
    'Pro 85x': 1999.0,
    'Combo 85x': 2499.0,
  };

  final Map<String, double> _storeMultiplier = {
    'Amazon': 1.00,
    'Flipkart': 0.96,
    'Croma': 1.04,
  };

  final Map<String, String> _storeUrls = {
    'Amazon': 'https://www.amazon.in',
    'Flipkart': 'https://www.flipkart.com',
    'Croma': 'https://www.croma.com',
  };

  final TextEditingController _affiliateLinkController = TextEditingController();
  final TextEditingController _upiIdController = TextEditingController();
  final TextEditingController _amountController = TextEditingController(text: '150');
  final ImagePicker _picker = ImagePicker();
  File? _qrPhotoFile;
  String _lastSubmittedInfo = '';

  final List> _history = [
    {
      'title': '85x Order #DS101',
      'status': 'Pending',
      'amount': '₹150',
    },
    {
      'title': '85x Order #DS102',
      'status': 'Confirmed',
      'amount': '₹220',
    },
    {
      'title': 'UPI Payout #PY09',
      'status': 'Paid',
      'amount': '₹150',
    },
  ];

  @override
  void dispose() {
    _affiliateLinkController.dispose();
    _upiIdController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  double get _currentPrice {
    final base = _variantBasePrice[_selectedVariant] ?? 1499.0;
    final mult = _storeMultiplier[_selectedStore] ?? 1.0;
    return base * mult;
  }

  void _resetCashbackStep() {
    if (_cashbackRevealed) {
      setState(() {
        _cashbackRevealed = false;
      });
    }
  }

  Future<void> _handleBuyNowTap() async {
    if (!_cashbackRevealed) {
      // 1st tap: calculate and show owner & customer cashback
      final ownerCb = (_currentPrice * _ownerCashbackPercent) / 100.0;
      final customerCb = (ownerCb * _customerSharePercent) / 100.0;

      setState(() {
        _shownOwnerCashback = ownerCb;
        _shownCustomerCashback = customerCb;
        _cashbackRevealed = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'कैशबैक दिख गया है! लिंक तैयार कर लें और दोबारा Buy Now दबाएं।',
          ),
        ),
      );
      return;
    }

    // 2nd tap: open custom affiliate link if entered, otherwise selected store URL
    final customLink = _affiliateLinkController.text.trim();
    final targetUrl = customLink.isNotEmpty
        ? customLink
        : (_storeUrls[_selectedStore] ?? 'https://www.amazon.in');

    final uri = Uri.tryParse(targetUrl);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('लिंक नहीं खुल सका, सही लिंक जांचें')),
      );
    }
  }

  Future<void> _pickQrPhoto() async {
    try {
      final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          _qrPhotoFile = File(picked.path);
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('फोटो चुनने में समस्या आई')),
      );
    }
  }

  void _submitPayoutRequest() {
    final upiId = _upiIdController.text.trim();
    final amt = _amountController.text.trim();
    final hasQrPhoto = _qrPhotoFile != null;

    if (upiId.isEmpty && !hasQrPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI ID टाइप करें या QR कोड की फोटो चुनें')),
      );
      return;
    }

    final methodLabel = [
      if (upiId.isNotEmpty) 'UPI: $upiId',
      if (hasQrPhoto) 'QR फोटो अटैच्ड',
    ].join(' + ');

    setState(() {
      _lastSubmittedInfo = '$methodLabel | राशि: ₹$amt';
      _history.insert(0, {
        'title': 'पेआउट ($methodLabel)',
        'status': 'Pending',
        'amount': '₹$amt',
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('पेआउट रिक्वेस्ट भेज दी गई है')),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Paid':
        return const Color(0xFF1E8E3E);
      case 'Confirmed':
        return const Color(0xFF1A73E8);
      default:
        return const Color(0xFFE37400);
    }
  }

  Widget _buildShopTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero Banner (Cashback hidden until 1st Buy Now tap)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00897B), Color(0xFF3949AB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 68,
                height: 68,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white54),
                ),
                child: const Text(
                  '85x',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '85x Smart Edition',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'कीमत: ₹${_currentPrice.toStringAsFixed(0)} • $_selectedStore',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _cashbackRevealed
                          ? 'कैशबैक अनलॉक हो गया है'
                          : 'कैशबैक देखने के लिए Buy Now दबाएं',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Variant Selector
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '85x वेरिएंट चुनें',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _variantBasePrice.keys.map((variant) {
                    final selected = _selectedVariant == variant;
                    return ChoiceChip(
                      label: Text(variant),
                      selected: selected,
                      selectedColor: const Color(0xFFB2DFDB),
                      onSelected: (_) {
                        setState(() {
                          _selectedVariant = variant;
                          _cashbackRevealed = false;
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Multi-Store Comparison
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'स्टोर तुलना (85x)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                ..._storeMultiplier.entries.map((entry) {
                  final base = _variantBasePrice[_selectedVariant] ?? 1499.0;
                  final price = base * entry.value;
                  final isPicked = _selectedStore == entry.key;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: isPicked
                          ? const Color(0xFF00897B)
                          : const Color(0xFFE0F2F1),
                      child: Text(
                        entry.key[0],
                        style: TextStyle(
                          color: isPicked ? Colors.white : const Color(0xFF00695C),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Text(
                      '₹${price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        _selectedStore = entry.key;
                        _cashbackRevealed = false;
                      });
                    },
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Shown ONLY after 1st Buy Now tap
        if (_cashbackRevealed) ...[
          Card(
            elevation: 0,
            color: const Color(0xFFE8F5E9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFF66BB6A)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'कैशबैक विवरण (पहली Buy Now क्लिक के बाद)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ओनर कैशबैक (${_ownerCashbackPercent.toStringAsFixed(0)}%): ₹${_shownOwnerCashback.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'कस्टमर कैशबैक (${_customerSharePercent.toStringAsFixed(0)}% शेयर): ₹${_shownCustomerCashback.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF00695C),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _affiliateLinkController,
                    decoration: const InputDecoration(
                      labelText: 'CashKaro / EarnKaro / ExtraPe लिंक (वैकल्पिक)',
                      hintText: 'https://...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Two-Step Buy Now Button
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _handleBuyNowTap,
            style: FilledButton.styleFrom(
              backgroundColor: _cashbackRevealed
                  ? const Color(0xFF1E8E3E)
                  : const Color(0xFF3949AB),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: Icon(
              _cashbackRevealed ? Icons.open_in_new : Icons.calculate,
            ),
            label: Text(
              _cashbackRevealed
                  ? 'Buy Now (अब ऐप / लिंक खोलें)'
                  : 'Buy Now (पहले कैशबैक देखें)',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPayoutTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'UPI ID (टेक्स्ट) और QR कोड फोटो',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _upiIdController,
                  decoration: const InputDecoration(
                    labelText: 'UPI ID टाइप करें',
                    hintText: 'उदाहरण: name@okaxis',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'राशि (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _pickQrPhoto,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(
                      _qrPhotoFile == null
                          ? 'QR कोड की फोटो चुनें'
                          : 'QR फोटो बदलें',
                    ),
                  ),
                ),
                if (_qrPhotoFile != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _qrPhotoFile!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitPayoutRequest,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00897B),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('पेआउट रिक्वेस्ट भेजें'),
                  ),
                ),
                if (_lastSubmittedInfo.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF66BB6A)),
                    ),
                    child: Text(
                      _lastSubmittedInfo,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'हिस्ट्री',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ..._history.map((item) {
          final st = item['status'] ?? 'Pending';
          return Card(
            elevation: 0,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(item['title'] ?? ''),
              subtitle: Text('राशि: ${item['amount'] ?? ''}'),
              trailing: Chip(
                label: Text(
                  st,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                backgroundColor: _statusColor(st),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAdminTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ओनर एडमिन पैनल (कैशबैक % सेटिंग)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                Text(
                  'ओनर कैशबैक %: ${_ownerCashbackPercent.toStringAsFixed(0)}%',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Slider(
                  value: _ownerCashbackPercent,
                  min: 1,
                  max: 35,
                  divisions: 34,
                  activeColor: const Color(0xFF3949AB),
                  label: '${_ownerCashbackPercent.toStringAsFixed(0)}%',
                  onChanged: (v) {
                    setState(() {
                      _ownerCashbackPercent = v;
                      _cashbackRevealed = false;
                    });
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'कस्टमर शेयर % (ओनर कैशबैक का): ${_customerSharePercent.toStringAsFixed(0)}%',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Slider(
                  value: _customerSharePercent,
                  min: 10,
                  max: 100,
                  divisions: 18,
                  activeColor: const Color(0xFF00897B),
                  label: '${_customerSharePercent.toStringAsFixed(0)}%',
                  onChanged: (v) {
                    setState(() {
                      _customerSharePercent = v;
                      _cashbackRevealed = false;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [_buildShopTab(), _buildPayoutTab(), _buildAdminTab()];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dhan Save',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00897B),
        foregroundColor: Colors.white,
      ),
      body: tabs[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          _resetCashbackStep();
          setState(() => _tabIndex = idx);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront), label: 'स्टोर'),
          NavigationDestination(icon: Icon(Icons.qr_code_2), label: 'UPI व QR'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings), label: 'एडमिन'),
        ],
      ),
    );
  }
}
