import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/cart_service.dart';
import '../cart/cart_page.dart';
import '../orders/orders_page.dart';
import '../profile/profile_page.dart';
import '../shop/shop_page.dart';
import 'home_page.dart';

/// The selected customer tab. main.dart reads it to decide what Back does.
final ValueNotifier<int> mainTabIndex = ValueNotifier<int>(0);

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.uid});

  final String uid;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    // Customers pay retail prices.
    CartService.instance.dealerMode = false;
    // Always start on Home.
    mainTabIndex.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(uid: widget.uid),
      const ShopPage(),
      CartPage(uid: widget.uid),
      OrdersPage(uid: widget.uid),
      ProfilePage(uid: widget.uid),
    ];

    return ValueListenableBuilder<int>(
      valueListenable: mainTabIndex,
      builder: (context, index, _) => Scaffold(
        body: IndexedStack(index: index, children: pages),
        bottomNavigationBar: ListenableBuilder(
          listenable: CartService.instance,
          builder: (context, _) {
            final count = CartService.instance.count;
            return NavigationBar(
              selectedIndex: index,
              indicatorColor: AppColors.primarySoft,
              onDestinationSelected: (i) => mainTabIndex.value = i,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home, color: AppColors.primary),
                  label: 'Home',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(
                    Icons.storefront,
                    color: AppColors.primary,
                  ),
                  label: 'Shop',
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
                    child: const Icon(
                      Icons.shopping_cart,
                      color: AppColors.primary,
                    ),
                  ),
                  label: 'Cart',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(
                    Icons.receipt_long,
                    color: AppColors.primary,
                  ),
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
      ),
    );
  }
}

class DealerPendingPage extends StatelessWidget {
  const DealerPendingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.hourglass_top,
                size: 56,
                color: AppColors.warning,
              ),
              const SizedBox(height: 16),
              const Text(
                'Account pending',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your dealer account is under review. We will notify you once it is approved.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.body),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
