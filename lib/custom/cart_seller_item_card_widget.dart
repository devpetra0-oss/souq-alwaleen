import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../helpers/system_config.dart';
import '../my_theme.dart';
import '../presenter/cart_provider.dart';
import 'box_decorations.dart';
import 'device_info.dart';
class CartSellerItemCardWidget extends StatelessWidget {
  final int sellerIndex;
  final int itemIndex;
  final CartProvider cartProvider;
  const CartSellerItemCardWidget(
      {super.key,
        required this.cartProvider,
        required this.sellerIndex,
        required this.itemIndex});
  @override
  Widget build(BuildContext context) {
    final cartItem = cartProvider.shopList[sellerIndex].cartItems[itemIndex];
    final bool isOutOfStock =
        (cartItem.digital ?? 0) == 0 && cartItem.stock == 0;
    final bool showQuantityControls =
        !isOutOfStock && (cartItem.digital ?? 0) != 1;
    return Container(
      height: 120,
      decoration: BoxDecoration(
          color: isOutOfStock ? Colors.grey.shade300 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 14,
              spreadRadius: 0.0,
              offset: const Offset(0.0, 4.0),
            ),
          ]),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            SizedBox(
              width: DeviceInfo(context).width! / 4,
              height: 120,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(14), right: Radius.zero),
                      child: CachedNetworkImage(
                        imageUrl: cartItem.productThumbnailImage ?? '',
                        fit: BoxFit.contain,
                        placeholder: (_, __) => Image.asset(
                          'assets/placeholder.png',
                          fit: BoxFit.contain,
                        ),
                        errorWidget: (_, __, ___) => Image.asset(
                          'assets/placeholder.png',
                          fit: BoxFit.contain,
                        ),
                      )),
                  if (isOutOfStock)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(14), right: Radius.zero),
                      ),
                      child: const Center(
                        child: Text(
                          'Out of Stock',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: DeviceInfo(context).width! / 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      cartItem.productName!,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.3),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 14.0),
                      child: Row(
                        children: [
                          Text(
                            SystemConfig.systemCurrency != null
                                ? cartItem.price!.replaceAll(
                                SystemConfig.systemCurrency!.code!,
                                SystemConfig.systemCurrency!.symbol!)
                                : cartItem.price!,
                            textAlign: TextAlign.left,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                            style: const TextStyle(
                                color: Colors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),

            Container(
              width: 32,
              margin: showQuantityControls
                  ? null
                  : const EdgeInsets.only(right: 8.0),
              child: Column(
                mainAxisAlignment: showQuantityControls
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () async {
                      cartProvider.onPressDelete(
                        context,
                        cartItem.id.toString(),
                      );
                    },
                    child: Padding(
                      padding: showQuantityControls
                          ? const EdgeInsets.only(bottom: 14.0)
                          : EdgeInsets.zero,
                      child: Image.asset(
                        'assets/trash.png',
                        height: 16,
                        color: MyTheme.delete_color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showQuantityControls)
              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (cartItem.auctionProduct == 0) {
                          cartProvider.onQuantityIncrease(
                              context, sellerIndex, itemIndex);
                        }
                      },
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration:
                        BoxDecorations.buildCartCircularButtonDecoration(),
                        child: Icon(
                          Icons.add,
                          color: cartItem.auctionProduct == 0
                              ? MyTheme.accent_color
                              : MyTheme.soft_accent_color,
                          size: 18,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
                      child: Text(
                        cartItem.quantity.toString(),
                        style: const TextStyle(
                            color: Colors.black, fontSize: 16),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (cartItem.auctionProduct == 0) {
                          cartProvider.onQuantityDecrease(
                              context, sellerIndex, itemIndex);
                        }
                      },
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration:
                        BoxDecorations.buildCartCircularButtonDecoration(),
                        child: Icon(
                          Icons.remove,
                          color: cartItem.auctionProduct == 0
                              ? MyTheme.accent_color
                              : MyTheme.grey_153,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              )
          ]),
    );
  }
}