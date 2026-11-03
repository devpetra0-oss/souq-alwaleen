import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/payment_restore_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/payment_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wallet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../helpers/main_helpers.dart';
import '../profile.dart';

class PaypalScreen extends StatefulWidget {
  double? amount;
  String payment_type;
  String? payment_method_key;
  var package_id;
  int? orderId;

  PaypalScreen({
    super.key,
    this.amount = 0.00,
    this.orderId = 0,
    this.payment_type = "",
    this.package_id = "0",
    this.payment_method_key = "",
  });

  @override
  _PaypalScreenState createState() => _PaypalScreenState();
}

class _PaypalScreenState extends State<PaypalScreen> {
  int? _combined_order_id = 0;
  bool _order_init = false;
  String? _initial_url = "";
  bool _initial_url_fetched = false;
  bool _failureHandled = false;

  bool get _isCartPayment => widget.payment_type == "cart_payment";

  // /order/store already created the order and emptied the cart, so on a
  // failed or abandoned cart payment, refill the cart (once) and tell the user.
  Future<void> _onPaymentNotCompleted([String source = "?"]) async {
    debugPrint("[K1] paypal: NOT COMPLETED from=$source "
        "_failureHandled=$_failureHandled isCart=$_isCartPayment "
        "_order_init=$_order_init mounted=$mounted");
    if (_failureHandled) {
      debugPrint("[K1] paypal: already handled -> ignored");
      return;
    }
    _failureHandled = true;
    if (!_isCartPayment || !_order_init) {
      debugPrint("[K1] paypal: PLAIN POP, helper skipped "
          "(not cart payment or order not created)");
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await PaymentRestoreHelper.restoreCartAfterFailedPayment(
      context,
      checkoutTotal: widget.amount,
      combinedOrderId: _combined_order_id,
    );
  }

  final WebViewController _webViewController = WebViewController();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    if (widget.payment_type == "cart_payment") {
      createOrder();
    }

    if (widget.payment_type != "cart_payment") {
      // on cart payment need proper order id
      getSetInitialUrl();
    }
  }

  createOrder() async {
    var orderCreateResponse = await PaymentRepository().getOrderCreateResponse(
      widget.payment_method_key,
    );

    debugPrint("[K1] paypal: order/store result=${orderCreateResponse.result} "
        "combined_order_id=${orderCreateResponse.combined_order_id} "
        "message=${orderCreateResponse.message}");
    if (orderCreateResponse.result == false) {
      debugPrint("[K1] paypal: order/store FAILED -> plain pop, no restore");
      ToastComponent.showDialog(orderCreateResponse.message);
      Navigator.of(context).pop();
      return;
    }

    _combined_order_id = orderCreateResponse.combined_order_id;
    _order_init = true;
    setState(() {});

    getSetInitialUrl();
  }

  getSetInitialUrl() async {
    var paypalUrlResponse;
    try {
      paypalUrlResponse = await PaymentRepository().getPaypalUrlResponse(
        widget.payment_type,
        _combined_order_id,
        widget.package_id,
        widget.amount,
        widget.orderId,
      );
    } catch (e) {
      debugPrint("[K1] paypal: URL request EXCEPTION $e mounted=$mounted");
      if (!mounted) return;
      ToastComponent.showDialog(
        AppLocalizations.of(context)!.payment_page_load_error,
      );
      await _onPaymentNotCompleted("url-exception");
      return;
    }

    debugPrint("[K1] paypal: URL response result=${paypalUrlResponse.result} "
        "url=${paypalUrlResponse.url} message=${paypalUrlResponse.message}");
    if (paypalUrlResponse.result == false) {
      ToastComponent.showDialog(paypalUrlResponse.message ?? "");
      await _onPaymentNotCompleted("url-result-false");
      return;
    }

    _initial_url = paypalUrlResponse.url;
    _initial_url_fetched = true;
    setState(() {});
    paypal();
    // print(_initial_url);
    // print(_initial_url_fetched);
  }

  paypal() {
    _webViewController
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (error) {
            // Sub-resource errors (images, scripts) are not fatal.
            debugPrint("[K1] paypal: web error mainFrame="
                "${error.isForMainFrame} code=${error.errorCode} "
                "desc=${error.description}");
            if (error.isForMainFrame != true) return;
            ToastComponent.showDialog(
              AppLocalizations.of(context)!.payment_page_load_error,
            );
            _onPaymentNotCompleted("web-error");
          },
          onPageFinished: (page) {
            debugPrint("[K1] paypal: page finished $page");
            if (page.contains("/paypal/payment/done")) {
              getData();
            } else if (page.contains("/paypal/payment/cancel")) {
              ToastComponent.showDialog(
                AppLocalizations.of(context)!.payment_cancelled_ucf,
              );
              _onPaymentNotCompleted("cancel-page");
              return;
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_initial_url!), headers: commonHeader);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection:
          app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      // Back (app bar or system) on a cart payment counts as "not completed".
      child: PopScope(
        canPop: !_isCartPayment || !_order_init,
        onPopInvokedWithResult: (didPop, result) {
          debugPrint("[K1] paypal: pop invoked didPop=$didPop "
              "_failureHandled=$_failureHandled");
          if (didPop) return;
          if (_failureHandled) {
            Navigator.of(context).pop();
            return;
          }
          _onPaymentNotCompleted("back");
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: buildAppBar(context),
          body: buildBody(),
        ),
      ),
    );
  }

  void getData() {
    _webViewController
        .runJavaScriptReturningResult("document.body.innerText")
        .then((data) {
          try {
          var responseJSON = jsonDecode(data as String);

          if (responseJSON.runtimeType == String) {
            responseJSON = jsonDecode(responseJSON);
          }

          print("responseJSON");
          print('order type${widget.payment_type}');
          print(responseJSON);

          if (responseJSON["result"] == false) {
            ToastComponent.showDialog(responseJSON["message"]);
            _onPaymentNotCompleted("final-response-false");
          } else if (responseJSON["result"] == true) {
            _failureHandled = true; // paid: back must not trigger a restore
            ToastComponent.showDialog(responseJSON["message"]);

            if (widget.payment_type == "cart_payment") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return OrderList(from_checkout: true);
                  },
                ),
              );
            } else if (widget.payment_type == "order_re_payment") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return OrderList(from_checkout: true);
                  },
                ),
              );
            } else if (widget.payment_type == "wallet_payment") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return Wallet(from_recharge: true);
                  },
                ),
              );
            } else if (widget.payment_type == "customer_package_payment") {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return Profile();
                  },
                ),
              );
            }
          }
          } catch (e) {
            // Unreadable final response: treat as not completed.
            debugPrint("[K1] paypal: final response unreadable: $e");
            _onPaymentNotCompleted("final-response-exception");
          }
        });
  }

  buildBody() {
    if (_order_init == false &&
        _combined_order_id == 0 &&
        widget.payment_type == "cart_payment") {
      return Container(
        child: Center(
          child: Text(AppLocalizations.of(context)!.creating_order),
        ),
      );
    } else if (_initial_url_fetched == false) {
      return Container(
        child: Center(
          child: Text(AppLocalizations.of(context)!.fetching_paypal_url),
        ),
      );
    } else {
      return SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          child: WebViewWidget(controller: _webViewController),
        ),
      );
    }
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      centerTitle: true,
      leading: Builder(
        builder:
            (context) => IconButton(
              icon: Icon(CupertinoIcons.arrow_left, color: MyTheme.dark_grey),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
      ),
      title: Text(
        AppLocalizations.of(context)!.pay_with_paypal,
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }
}
