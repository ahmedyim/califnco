import 'package:flutter/material.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.capacity,
    required this.price,
    required this.wholesalePrice,
  });

  final String id;
  final String name;
  final String category;
  final String capacity;

  /// Retail price in rupees.
  final int price;

  /// Dealer price in rupees. Used when a dealer is logged in.
  final int wholesalePrice;

  IconData get icon {
    switch (category) {
      case 'Purifiers':
        return Icons.water_drop_outlined;
      case 'Dispensers':
        return Icons.local_drink_outlined;
      case 'Pumps':
        return Icons.settings_outlined;
      case 'Filters':
        return Icons.filter_alt_outlined;
      case 'Spares':
        return Icons.build_outlined;
      default:
        return Icons.water_drop_outlined;
    }
  }
}