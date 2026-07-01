import 'package:active_ecommerce_cms_demo_app/presenter/cart_provider.dart';
import 'package:flutter/material.dart';

import 'cart_seller_item_card_widget.dart';

class CartSellerItemListWidget extends StatelessWidget {
  final int sellerIndex;
  final CartProvider cartProvider;
  final BuildContext? context;

  const CartSellerItemListWidget({
    super.key,
    required this.sellerIndex,
    required this.cartProvider,
    this.context,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemCount: cartProvider.shopList[sellerIndex].cartItems.length,
      scrollDirection: Axis.vertical,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemBuilder: (context, index) {
        return CartSellerItemCardWidget(
          sellerIndex: sellerIndex,
          itemIndex: index,
          cartProvider: cartProvider,
        );
      },
    );
  }
}
