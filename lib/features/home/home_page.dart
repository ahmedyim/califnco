import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../data/models/product.dart';
import '../../data/seed/products.dart';
import '../../services/cart_service.dart';
import '../shop/product_detail_page.dart';
import '../shop/shop_page.dart';
import 'daily_post_card.dart';
import 'account_summary_card.dart';
import '../services/service_booking_page.dart';

/// Opens the Shop as its own screen, with an optional category or search.
void _openShop(
  BuildContext context, {
  String category = 'All',
  String query = '',
}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ShopPage(initialCategory: category, initialQuery: query),
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.uid});

  final String uid;

  static const _categories = <_Category>[
    _Category('Purifiers', Icons.water_drop_outlined),
    _Category('Dispensers', Icons.local_drink_outlined),
    _Category('Pumps', Icons.settings_outlined),
    _Category('Filters', Icons.filter_alt_outlined),
    _Category('Spares', Icons.build_outlined),
    _Category('Service', Icons.handyman_outlined),
  ];

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Changing this value rebuilds the live sections and re-subscribes to Firestore.
  int _reloadCount = 0;

  Future<void> _reload() async {
    setState(() => _reloadCount++);
    // Short pause so the pull-to-refresh spinner stays visible.
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    final featured = kProducts.take(4).toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            KeyedSubtree(
              key: ValueKey('header-$_reloadCount'),
              child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  final name =
                      snapshot.data?.data()?['name'] as String? ?? 'there';
                  return _Header(name: name, onReload: _reload);
                },
              ),
            ),
            const SizedBox(height: 16),
            const _SearchBar(),
            const SizedBox(height: 16),
            AccountSummaryCard(uid: widget.uid),
            const SizedBox(height: 24),
            const _SectionTitle('Product of the day', onViewAll: _noop),
            const SizedBox(height: 12),
            const DailyPostCard(),
            const SizedBox(height: 24),
            _SectionTitle('Categories', onViewAll: () => _openShop(context)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.95,
              children: [
                for (final c in HomePage._categories)
                  _CategoryTile(
                    category: c,
                    onTap: () {
                      if (c.label == 'Service') {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ServiceBookingPage(uid: widget.uid),
                          ),
                        );
                      } else {
                        _openShop(context, category: c.label);
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionTitle('Featured', onViewAll: () => _openShop(context)),
            const SizedBox(height: 12),
            _FeaturedRow(
              key: ValueKey('featured-$_reloadCount'),
              products: featured,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.onReload});

  final String name;
  final Future<void> Function() onReload;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Good morning,',
                style: TextStyle(fontSize: 13, color: AppColors.body),
              ),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Reload',
          onPressed: () async {
            await onReload();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Dashboard reloaded'),
                  duration: Duration(seconds: 1),
                ),
              );
            }
          },
          icon: const Icon(Icons.refresh, color: AppColors.ink),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No new notifications')),
            );
          },
          icon: const Icon(Icons.notifications_none, color: AppColors.ink),
        ),
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.primarySoft,
          child: Icon(Icons.person_outline, color: AppColors.primary, size: 20),
        ),
      ],
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final query = value.trim();
    if (query.isEmpty) return;
    _openShop(context, query: query);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onSubmitted: _submit,
      decoration: InputDecoration(
        hintText: 'Search purifiers, filters, spares',
        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
        prefixIcon: const Icon(Icons.search, color: AppColors.body),
        suffixIcon: IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.arrow_forward, color: AppColors.primary),
          onPressed: () => _submit(_controller.text),
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your water plan',
            style: TextStyle(color: Color(0xFFDBEAFE), fontSize: 12),
          ),
          const SizedBox(height: 6),
          const Text(
            'Filter change due soon',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Service booking coming soon')),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              foregroundColor: Colors.white,
            ),
            child: const Text('Book service'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.onViewAll});

  final String title;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'View all',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final _Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(category.icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                category.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedRow extends StatefulWidget {
  const _FeaturedRow({super.key, required this.products});

  final List<Product> products;

  @override
  State<_FeaturedRow> createState() => _FeaturedRowState();
}

class _FeaturedRowState extends State<_FeaturedRow> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 240,
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: ListView.separated(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: widget.products.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => _ProductCard(product: widget.products[i]),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductDetailPage(product: product),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 90,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFEFB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(product.icon, color: AppColors.accent, size: 36),
                ),
                const SizedBox(height: 8),
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        rupees(product.price),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Add to cart',
                      onPressed: () {
                        CartService.instance.add(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${product.name} added to cart'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.add_circle,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Category {
  const _Category(this.label, this.icon);

  final String label;
  final IconData icon;
}

void _noop() {}
