import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'contact_support_screen.dart';
import 'my_tickets_screen.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _search = TextEditingController();

  String _selectedCategory = 'All';
  String _query = '';

  final List<FaqItem> _faqs = const [
    FaqItem(
      id: 1,
      category: 'Scan',
      question: 'How do I scan a product?',
      answer:
          'Go to the Scan tab, point your camera at the product barcode, and place the barcode inside the green frame. If the product exists in the system, it will be added to your cart automatically.',
    ),
    FaqItem(
      id: 2,
      category: 'Scan',
      question: 'What should I do if the barcode scan does not work?',
      answer:
          'Make sure the barcode is clear, not blurry, and inside the green frame. You can also turn on your phone flashlight if the area is dark. If scanning still fails, type the barcode manually in the barcode input field and press Add.',
    ),
    FaqItem(
      id: 3,
      category: 'Cart',
      question: 'How do I add items to cart?',
      answer:
          'You can add items by scanning their barcode from the Scan page or by pressing the Add button on the product list. The cart will update automatically after an item is added.',
    ),
    FaqItem(
      id: 4,
      category: 'Cart',
      question: 'How do I remove an item from my cart?',
      answer:
          'Open the Cart tab and reduce the item quantity or remove the item from the cart. The total amount will update based on the latest cart items.',
    ),
    FaqItem(
      id: 5,
      category: 'Payment',
      question: 'How do I checkout?',
      answer:
          'After adding products to your cart, go to the Cart page and continue to payment. Once payment is completed, the system will generate an order receipt with a QR code.',
    ),
    FaqItem(
      id: 6,
      category: 'QR Receipt',
      question: 'What is the QR receipt used for?',
      answer:
          'The QR receipt is used for exit verification. After checkout, show the QR receipt to the admin or staff. They will scan it to verify that your transaction is valid.',
    ),
    FaqItem(
      id: 7,
      category: 'QR Receipt',
      question: 'Why does my QR receipt expire?',
      answer:
          'For security reasons, the QR receipt is only valid for 10 minutes. This prevents old QR codes from being reused after checkout.',
    ),
    FaqItem(
      id: 8,
      category: 'QR Receipt',
      question: 'Can I reuse the same QR receipt?',
      answer:
          'No. Once a QR receipt has been scanned successfully, it cannot be reused. If the same QR is scanned again, the system will mark it as reused.',
    ),
    FaqItem(
      id: 9,
      category: 'Account',
      question: 'How do I reset my password?',
      answer:
          'On the login page, tap Forgot password. Enter your registered email and the system will send a reset token. Use that token on the reset password page to create a new password.',
    ),
    FaqItem(
      id: 10,
      category: 'Account',
      question: 'Can I edit my profile?',
      answer:
          'Yes. Go to Profile, then tap Edit Profile. You can update your name and email information from there.',
    ),
    FaqItem(
      id: 11,
      category: 'Favourites',
      question: 'How do favourites work?',
      answer:
          'Tap the heart icon on a product to save it as a favourite. You can view all saved products from the Fav tab. You can also remove a product from favourites by tapping the heart again.',
    ),
    FaqItem(
      id: 12,
      category: 'Products',
      question: 'Why is a product image not loading?',
      answer:
          'Product images require the phone to connect to the backend server. Make sure your phone and laptop are on the same WiFi or hotspot, and make sure the API IP address in the app is correct.',
    ),
    FaqItem(
      id: 13,
      category: 'Products',
      question: 'Why can’t I find a product?',
      answer:
          'Try searching by product name, category, or barcode. The product may also be disabled by the admin, out of stock, or not yet added into the system.',
    ),
    FaqItem(
      id: 14,
      category: 'Support',
      question: 'How do I contact support?',
      answer:
          'Go to Help Center and tap New Ticket. Write your issue clearly and submit it. You can check replies from My Tickets.',
    ),
    FaqItem(
      id: 15,
      category: 'Support',
      question: 'Where can I see my support ticket replies?',
      answer:
          'Open Help Center and tap My Tickets. You can view your previous tickets and continue the conversation in the existing ticket thread.',
    ),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final set = <String>{'All'};

    for (final faq in _faqs) {
      if (faq.category.trim().isNotEmpty) {
        set.add(faq.category.trim());
      }
    }

    final list = set.toList();
    list.sort((a, b) {
      if (a == 'All') return -1;
      if (b == 'All') return 1;
      return a.compareTo(b);
    });

    return list;
  }

  List<FaqItem> get _filteredFaqs {
    final q = _query.trim().toLowerCase();

    return _faqs.where((faq) {
      final matchCategory = _selectedCategory == 'All' ||
          faq.category.toLowerCase() == _selectedCategory.toLowerCase();

      final matchSearch = q.isEmpty ||
          faq.question.toLowerCase().contains(q) ||
          faq.answer.toLowerCase().contains(q) ||
          faq.category.toLowerCase().contains(q);

      return matchCategory && matchSearch;
    }).toList();
  }

  void _clearSearch() {
    _search.clear();
    setState(() {
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final faqs = _filteredFaqs;
    final categories = _categories;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Help Center'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _selectedCategory = 'All';
                _query = '';
                _search.clear();
              });
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.support_agent,
                  color: AppColors.primary,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Need help? Search the FAQ, create a support ticket, or continue chatting in your existing ticket threads.',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.subtext,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          TextField(
            controller: _search,
            onChanged: (value) {
              setState(() {
                _query = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search FAQ...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),

          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final category = categories[index];
                final selected = category == _selectedCategory;

                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: selected ? Colors.white : AppColors.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          if (faqs.isEmpty)
            const _EmptyFaq()
          else
            ...faqs.map(
              (faq) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FaqTile(
                  category: faq.category,
                  question: faq.question,
                  answer: faq.answer,
                ),
              ),
            ),

          const SizedBox(height: 18),

          const Text(
            'Support',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.chat_bubble_outline,
                  title: 'New Ticket',
                  subtitle: 'Create support ticket',
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ContactSupportScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionCard(
                  icon: Icons.confirmation_num_outlined,
                  title: 'My Tickets',
                  subtitle: 'Open ticket threads',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyTicketsScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FaqItem {
  final int id;
  final String category;
  final String question;
  final String answer;

  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
  });
}

class _FaqTile extends StatelessWidget {
  final String category;
  final String question;
  final String answer;

  const _FaqTile({
    required this.category,
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F7EF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                category,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: const TextStyle(
                color: AppColors.subtext,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.subtext,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFaq extends StatelessWidget {
  const _EmptyFaq();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text(
        'No FAQ found. Please try a different search.',
        style: TextStyle(
          color: AppColors.subtext,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}