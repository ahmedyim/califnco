import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/cart_service.dart';
import '../cart/cart_page.dart';
import '../orders/orders_page.dart';
import '../profile/profile_page.dart';
import 'dealer_catalog_page.dart';
import 'dealer_home_page.dart';

class DealerShell extends StatefulWidget {
  const DealerShell({super.key, required this.uid});

  final String uid;

  @override
  State<DealerShell> createState() => _DealerShellState();
}

class _DealerShellState extends State<DealerShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Dealers see wholesale prices and the bulk discount.
    CartService.instance.dealerMode = true;
  }

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DealerHomePage(uid: widget.uid, onBrowse: () => _go(1)),
      DealerCatalogPage(onViewCart: () => _go(2)),
      CartPage(uid: widget.uid),
      OrdersPage(uid: widget.uid),
      ProfilePage(uid: widget.uid),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: ListenableBuilder(
        listenable: CartService.instance,
        builder: (context, _) {
          final count = CartService.instance.count;
          return NavigationBar(
            selectedIndex: _index,
            indicatorColor: AppColors.primarySoft,
            onDestinationSelected: _go,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: AppColors.primary),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2, color: AppColors.primary),
                label: 'Catalog',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.shopping_cart, color: AppColors.primary),
                ),
                label: 'Cart',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long, color: AppColors.primary),
                label: 'Orders',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person, color: AppColors.primary),
                label: 'Profile',
              ),
            ],
          );
        },
      ),
    );
  }
}