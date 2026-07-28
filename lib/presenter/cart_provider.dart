// import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
// import 'package:active_ecommerce_cms_demo_app/data_model/cart_response.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
// import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
// import 'package:active_ecommerce_cms_demo_app/repositories/cart_repository.dart';
// import 'package:flutter/material.dart';
// import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:provider/provider.dart';

// import '../custom/aiz_route.dart';
// import '../helpers/shared_value_helper.dart';
// import '../screens/checkout/select_address.dart';
// import '../screens/guest_checkout_pages/guest_checkout_address.dart';

// class CartProvider extends ChangeNotifier {
//   GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
//   ScrollController _mainScrollController = ScrollController();
//   List _shopList = [];
//   CartResponse? _shopResponse;
//   bool _isInitial = true;
//   double _cartTotal = 0.00;
//   String _cartTotalString = ". . .";

//   GlobalKey<ScaffoldState> get scaffoldKey => _scaffoldKey;
//   ScrollController get mainScrollController => _mainScrollController;
//   List get shopList => _shopList;
//   CartResponse? get shopResponse => _shopResponse;
//   bool get isInitial => _isInitial;
//   double get cartTotal => _cartTotal;
//   String get cartTotalString => _cartTotalString;

//   void initState(BuildContext context) {
//     fetchData(context);
//   }

//   void dispose() {
//     _mainScrollController.dispose();
//   }

//   Future<void> fetchData(BuildContext context) async {
//     getCartCount(context);
//     CartResponse cartResponseList =
//         await CartRepository().getCartResponseList(user_id.$);

//     if (cartResponseList.data != null && cartResponseList.data!.length > 0) {
//       _shopList = cartResponseList.data!;
//       _shopResponse = cartResponseList;

//       // Recalculate totals with the updated response
//       getSetCartTotal();
//     }
//     _isInitial = false;

//     notifyListeners();
//   }

//   void getCartCount(BuildContext context) {
//     Provider.of<CartCounter>(context, listen: false).getCount();
//   }

//   void getSetCartTotal() {
//     double total = 0.0;

//     // Iterate through the _shopList to calculate the total
//     for (var shop in _shopList) {
//       if (shop.cartItems != null) {
//         for (var item in shop.cartItems) {
//           // Ensure price and quantity are numeric
//           double price = double.tryParse(item.price.toString()) ?? 0.0;
//           int quantity = int.tryParse(item.quantity.toString()) ?? 0;

//           total += price * quantity;
//         }
//       }
//     }

//     _cartTotal = total;

//     // Format the total as a string using the system's currency
//     _cartTotalString = "${SystemConfig.systemCurrency!.symbol}$total";

//     notifyListeners();
//   }

//   void onQuantityIncrease(
//       BuildContext context, int sellerIndex, int itemIndex) {
//     if (_shopList[sellerIndex].cartItems[itemIndex].quantity <
//         _shopList[sellerIndex].cartItems[itemIndex].upperLimit) {
//       _shopList[sellerIndex].cartItems[itemIndex].quantity++;
//       notifyListeners();
//       process(context, mode: "update");
//     } else {
//       ToastComponent.showDialog(
//           "${AppLocalizations.of(context)!.cannot_order_more_than} ${_shopList[sellerIndex].cartItems[itemIndex].upperLimit} ${AppLocalizations.of(context)!.items_of_this_all_lower}",
//           gravity: ToastGravity.CENTER,
//           duration: Toast.LENGTH_LONG);
//     }
//   }

//   void onQuantityDecrease(
//       BuildContext context, int sellerIndex, int itemIndex) {
//     if (_shopList[sellerIndex].cartItems[itemIndex].quantity >
//         _shopList[sellerIndex].cartItems[itemIndex].lowerLimit) {
//       _shopList[sellerIndex].cartItems[itemIndex].quantity--;
//       notifyListeners();
//       process(context, mode: "update");
//     } else {
//       ToastComponent.showDialog(
//         "${AppLocalizations.of(context)!.cannot_order_more_than} ${_shopList[sellerIndex].cartItems[itemIndex].lowerLimit} ${AppLocalizations.of(context)!.items_of_this_all_lower}",
//       );
//     }
//   }

//   Future<void> onPressDelete(BuildContext context, String cartId) async {
//     final confirmed = await _confirmDelete(context);
//     if (!confirmed) return;

//     try {
//       final response =
//           await CartRepository().getCartDeleteResponse(int.parse(cartId));

//       if (response.result == true) {
//         // Remove the item from _shopList
//         for (var shop in _shopList) {
//           if (shop.cartItems != null) {
//             shop.cartItems.removeWhere((item) => item.id.toString() == cartId);
//           }
//         }

//         // Recalculate totals after removing the item
//         getSetCartTotal();

//         // Notify listeners to update the UI
//         notifyListeners();

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("Item removed successfully")),
//         );
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("Failed to remove item: ${response.message}")),
//         );
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Error: ${e.toString()}")),
//       );
//     }
//   }

//   Future<bool> _confirmDelete(BuildContext context) async {
//     return await showDialog(
//           context: context,
//           builder: (context) => AlertDialog(
//             title: Text("Confirm Delete"),
//             content: Text("Are you sure you want to delete this item?"),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.of(context).pop(false),
//                 child: Text("Cancel"),
//               ),
//               TextButton(
//                 onPressed: () => Navigator.of(context).pop(true),
//                 child: Text("Delete"),
//               ),
//             ],
//           ),
//         ) ??
//         false;
//   }

//   void onPressUpdate(BuildContext context) {
//     process(context, mode: "update");
//   }

//   void onPressProceedToShipping(BuildContext context) {
//     process(context, mode: "proceed_to_shipping");
//   }

//   void process(BuildContext context, {required String mode}) async {
//     var cartIds = [];
//     var cartQuantities = [];
//     if (_shopList.length > 0) {
//       _shopList.forEach((shop) {
//         if (shop.cartItems.length > 0) {
//           shop.cartItems.forEach((cartItem) {
//             cartIds.add(cartItem.id);
//             cartQuantities.add(cartItem.quantity);
//           });
//         }
//       });
//     }

//     if (cartIds.length == 0) {
//       ToastComponent.showDialog(
//         AppLocalizations.of(context)!.cart_is_empty,
//       );
//       return;
//     }

//     var cartIdsString = cartIds.join(',').toString();
//     var cartQuantitiesString = cartQuantities.join(',').toString();

//     var cartProcessResponse = await CartRepository()
//         .getCartProcessResponse(cartIdsString, cartQuantitiesString);

//     if (cartProcessResponse.result == false) {
//       ToastComponent.showDialog(
//         cartProcessResponse.message,
//       );
//     } else {
//       if (mode == "update") {
//         fetchData(context);
//       } else if (mode == "proceed_to_shipping") {
//         if (guest_checkout_status.$ && !is_logged_in.$) {
//           // Handle guest checkout logic
//           // For example, navigate to guest checkout page
//           Navigator.push(context, MaterialPageRoute(builder: (context) {
//             return GuestCheckoutAddress();
//           }));
//         } else {
//           // Navigate to select address page
//           // Example:
//           AIZRoute.push(context, SelectAddress()).then((value) {
//             onPopped(context, value);
//           });
//         }
//       }
//     }
//   }

//   Future<void> reset() async {
//     _shopList.clear();
//     _isInitial = true;
//     _cartTotal = 0.00;
//     _cartTotalString = ". . .";
//     notifyListeners();
//   }

//   Future<void> onRefresh(BuildContext context) async {
//     reset();
//     fetchData(context);
//   }

//   void onPopped(BuildContext context, dynamic value) {
//     reset();
//     fetchData(context);
//   }
// }

import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/cart_repository.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';

import '../custom/aiz_route.dart';
import '../custom/btn.dart';
import '../helpers/shared_value_helper.dart';
import '../my_theme.dart';
import '../screens/checkout/select_address.dart';
import '../screens/guest_checkout_pages/guest_checkout_address.dart';

class CartProvider extends ChangeNotifier {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _mainScrollController = ScrollController();
  List _shopList = [];
  CartResponse? _shopResponse;
  bool _isInitial = true;
  double _cartTotal = 0.00;
  String _cartTotalString = ". . .";

  GlobalKey<ScaffoldState> get scaffoldKey => _scaffoldKey;
  ScrollController get mainScrollController => _mainScrollController;
  List get shopList => _shopList;
  CartResponse? get shopResponse => _shopResponse;
  bool get isInitial => _isInitial;
  double get cartTotal => _cartTotal;
  String get cartTotalString => _cartTotalString;

  void initState(BuildContext context) {
    fetchData(context);
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }
  //for checking cart item availabe or it is digital product.
  bool get isAnyItemOutOfStock {
    if (shopList.isEmpty) {
      return false;
    }
    return shopList.any((seller) => seller.cartItems
        .any((item) => (item.digital ?? 0) == 0 && item.stock == 0));
  }
  void fetchData(BuildContext context) async {
    getCartCount(context);
    CartResponse cartResponseList = await CartRepository().getCartResponseList(
      user_id.$,
    );

    if (cartResponseList.data != null && cartResponseList.data!.isNotEmpty) {
      _shopList = cartResponseList.data!;
      _shopResponse = cartResponseList;
      _applyServerTotal();
    }
    _isInitial = false;
    notifyListeners();
  }

  void getCartCount(BuildContext context) {
    Provider.of<CartCounter>(context, listen: false).getCount();
  }

  // Use server-computed grand total (handles discounts, coupons, etc.)
  void _applyServerTotal() {
    if (_shopResponse?.grandTotal == null) return;
    _cartTotalString = _shopResponse!.grandTotal!.replaceAll(
      SystemConfig.systemCurrency!.code!,
      SystemConfig.systemCurrency!.symbol!,
    );
  }

  // item.price is a pre-formatted currency string (e.g. contains the currency
  // code, same as what the ".replaceAll(code, symbol)" display calls expect),
  // not a plain number — strip everything but digits/decimal point first.
  double _parsePrice(String? raw) {
    if (raw == null) return 0.0;
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }

  // item.price from the server is a line total for the item's *current*
  // quantity (e.g. "USD36.00" for qty 3 at $12/unit), not a flat per-unit
  // price. When +/- changes the quantity locally, rebase it to the new
  // quantity so it stays an accurate line total instead of going stale.
  void _rebaseItemPriceForQuantity(dynamic item, int newQuantity) {
    final oldQuantity = item.quantity ?? 0;
    if (oldQuantity <= 0) return;
    final unitPrice = _parsePrice(item.price?.toString()) / oldQuantity;
    final code = SystemConfig.systemCurrency?.code ?? '';
    item.price = '$code${(unitPrice * newQuantity).toStringAsFixed(2)}';
  }

  // Optimistic local total — used after quantity changes to give instant feedback.
  void _recomputeLocalTotal() {
    double total = 0.0;
    final sym = SystemConfig.systemCurrency?.symbol ?? '';
    for (var shop in _shopList) {
      double shopTotal = 0.0;
      for (var item in shop.cartItems) {
        // item.price is already a line total for its current quantity.
        shopTotal += _parsePrice(item.price?.toString());
      }
      // Keep each seller's subtotal row (e.g. "Inhouse") in sync too.
      shop.subTotal = '$sym${shopTotal.toStringAsFixed(2)}';
      total += shopTotal;
    }
    _cartTotalString = '$sym${total.toStringAsFixed(2)}';
  }

  // Keep for external callers
  void getSetCartTotal() => _applyServerTotal();

  void onQuantityIncrease(
    BuildContext context,
    int sellerIndex,
    int itemIndex,
  ) {
    final item = _shopList[sellerIndex].cartItems[itemIndex];
    if (item.quantity < item.upperLimit) {
      _rebaseItemPriceForQuantity(item, item.quantity + 1);
      item.quantity++;
      notifyListeners();
      process(context, mode: "update");
    } else {
      ToastComponent.showDialog(
        "${AppLocalizations.of(context)!.cannot_order_more_than} ${item.upperLimit} ${AppLocalizations.of(context)!.items_of_this_all_lower}",
        gravity: ToastGravity.CENTER,
        duration: Toast.LENGTH_LONG,
      );
    }
  }

  void onQuantityDecrease(
    BuildContext context,
    int sellerIndex,
    int itemIndex,
  ) {
    final item = _shopList[sellerIndex].cartItems[itemIndex];
    if (item.quantity > item.lowerLimit) {
      _rebaseItemPriceForQuantity(item, item.quantity - 1);
      item.quantity--;
      notifyListeners();
      process(context, mode: "update");
    } else {
      ToastComponent.showDialog(
        "${AppLocalizations.of(context)!.cannot_order_more_than} ${item.lowerLimit} ${AppLocalizations.of(context)!.items_of_this_all_lower}",
      );
    }
  }

  void onPressDelete(BuildContext context, String cartId) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            backgroundColor: Colors.white,
            contentPadding: EdgeInsets.only(
              top: 30.0,
              left: 2.0,
              right: 2.0,
              bottom: 20.0,
            ),
            content: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 16.0,
              ),
              child: Text(
                textAlign: TextAlign.center,
                AppLocalizations.of(context)!.are_you_sure_to_remove_this_item,
                maxLines: 3,
                style: TextStyle(color: MyTheme.font_grey, fontSize: 20),
              ),
            ),
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MyTheme.accent_color,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    ),
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                    child: Text(
                      AppLocalizations.of(context)!.cancel_ucf,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  SizedBox(width: 12),
                  // Confirm Button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MyTheme.golden,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20), // 👈 round border
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    ),
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                      confirmDelete(context, cartId);
                    },
                    child: Text(
                      AppLocalizations.of(context)!.confirm_ucf,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  // Btn.basic(
                  //   color: MyTheme.accent_color,
                  //   child: Text(
                  //     AppLocalizations.of(context)!.cancel_ucf,
                  //     style: TextStyle(color: Colors.white),
                  //   ),
                  //   onPressed: () {
                  //     Navigator.of(context, rootNavigator: true).pop();
                  //   },
                  // ),
                  // Btn.basic(
                  //   color: MyTheme.golden,
                  //   child: Text(
                  //     AppLocalizations.of(context)!.confirm_ucf,
                  //     style: TextStyle(color: Colors.white),
                  //   ),
                  //   onPressed: () {
                  //     Navigator.of(context, rootNavigator: true).pop();
                  //     confirmDelete(context, cartId);
                  //   },
                  // ),
                ],
              ),
            ],
          ),
    );
  }

  void confirmDelete(BuildContext context, String cartId) async {
    var cartDeleteResponse = await CartRepository().getCartDeleteResponse(
      int.parse(cartId),
    );

    if (cartDeleteResponse.result == true) {
      ToastComponent.showDialog(cartDeleteResponse.message);

      reset();
      fetchData(context);
    } else {
      ToastComponent.showDialog(cartDeleteResponse.message);
    }
  }

  void onPressUpdate(BuildContext context) {
    process(context, mode: "update");
  }

  void onPressProceedToShipping(BuildContext context) {
    process(context, mode: "proceed_to_shipping");
  }

  void process(BuildContext context, {required String mode}) async {
    var cartIds = [];
    var cartQuantities = [];
    if (_shopList.isNotEmpty) {
      for (var shop in _shopList) {
        if (shop.cartItems.length > 0) {
          shop.cartItems.forEach((cartItem) {
            cartIds.add(cartItem.id);
            cartQuantities.add(cartItem.quantity);
          });
        }
      }
    }

    if (cartIds.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context)!.cart_is_empty);
      return;
    }

    var cartIdsString = cartIds.join(',').toString();
    var cartQuantitiesString = cartQuantities.join(',').toString();

    var cartProcessResponse = await CartRepository().getCartProcessResponse(
      cartIdsString,
      cartQuantitiesString,
    );

    if (cartProcessResponse.result == false) {
      ToastComponent.showDialog(cartProcessResponse.message);
    } else {
      if (mode == "update") {
        // Quantities already updated optimistically — recompute total locally.
        // Avoids a full refetch API call on every +/- tap.
        _recomputeLocalTotal();
        notifyListeners();
      } else if (mode == "proceed_to_shipping") {
        if (guest_checkout_status.$ && !is_logged_in.$) {
          // Handle guest checkout logic
          // For example, navigate to guest checkout page
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) {
                return GuestCheckoutAddress();
              },
            ),
          );
        } else {
          // Navigate to select address page
          // Example:
          AIZRoute.push(context, SelectAddress()).then((value) {
            onPopped(context, value);
          });
        }
      }
    }
  }

  void reset() {
    _shopList.clear();
    _isInitial = true;
    _cartTotal = 0.00;
    _cartTotalString = ". . .";
    notifyListeners();
  }

  Future<void> onRefresh(BuildContext context) async {
    reset();
    fetchData(context);
  }

  void onPopped(BuildContext context, dynamic value) {
    reset();
    fetchData(context);
  }
}
