import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../helpers/system_config.dart';
import '../my_theme.dart';
import '../presenter/cart_provider.dart';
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
              color: Colors.black.withOpacity(0.10),
              blurRadius: 10,
              spreadRadius: 0.0,
              offset: const Offset(0.0, 4.0),
            ),
          ]),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              flex: 3,
              child: SizedBox(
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
            ),
            Expanded(
              flex: 4,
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
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.3),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 10.0),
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
                                fontSize: 18,
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    if (_unitPriceLabel(cartItem) != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Text(
                          _unitPriceLabel(cartItem)!,
                          style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showQuantityControls)
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xffF2F2F2),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (cartItem.auctionProduct == 0) {
                                cartProvider.onQuantityDecrease(
                                    context, sellerIndex, itemIndex);
                              }
                            },
                            child: SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.remove,
                                color: cartItem.auctionProduct == 0
                                    ? MyTheme.accent_color
                                    : MyTheme.grey_153,
                                size: 18,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 26,
                            child: Text(
                              cartItem.quantity.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              if (cartItem.auctionProduct == 0) {
                                cartProvider.onQuantityIncrease(
                                    context, sellerIndex, itemIndex);
                              }
                            },
                            child: SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.add,
                                color: cartItem.auctionProduct == 0
                                    ? MyTheme.accent_color
                                    : MyTheme.soft_accent_color,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(width: 6),
                  GestureDetector(
                    onTap: () async {
                      cartProvider.onPressDelete(
                        context,
                        cartItem.id.toString(),
                      );
                    },
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Center(
                        child: Image.asset(
                          'assets/trash.png',
                          height: 16,
                          color: MyTheme.delete_color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ]),
    );
  }

  // cartItem.price is a line total for the current quantity (see
  // CartProvider._rebaseItemPriceForQuantity) - derive a "unit x qty" caption
  // instead of guessing at a separate unit-price field that doesn't exist.
  String? _unitPriceLabel(dynamic cartItem) {
    final qty = (cartItem.quantity ?? 0) as int;
    if (qty <= 1) return null;
    final raw = cartItem.price?.toString();
    if (raw == null) return null;
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    final lineTotal = double.tryParse(cleaned);
    if (lineTotal == null) return null;
    final unit = lineTotal / qty;
    final symbol = SystemConfig.systemCurrency?.symbol ?? '';
    return '$symbol${unit.toStringAsFixed(2)} x $qty';
  }
}