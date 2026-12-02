import 'package:flutter/material.dart';

import '../../core/utils/money.dart';
import '../../data/models/product.dart';
import '../../services/cart_service.dart';

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest, // ✅ Dynamic background
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              product.icon,
              color: scheme.primary, // ✅ Dynamic icon color
              size: 96,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            product.name,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface, // ✅ Dynamic text color
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.capacity,
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurfaceVariant, // ✅ Dynamic subtitle color
            ),
          ),
          const SizedBox(height: 12),
          Text(
            rupees(product.price),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: scheme.primary, // ✅ Dynamic primary color
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Free installation and 1-year warranty.',
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () {
                CartService.instance.add(product);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${product.name} added to cart')),
                );
              },
              child: const Text(
                'Add to cart',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
