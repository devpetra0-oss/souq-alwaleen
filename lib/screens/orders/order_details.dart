import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/order_item_response.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:active_ecommerce_cms_demo_app/custom/box_decorations.dart';
import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
import 'package:active_ecommerce_cms_demo_app/custom/confirm_dialog.dart';
import 'package:active_ecommerce_cms_demo_app/custom/device_info.dart';
import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/info_dialog.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/status_badge.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/order_detail_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/order_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/refund_request_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/checkout.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/screens/refund_request.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class OrderDetails extends StatefulWidget {
  int? id;
  final bool from_notification;
  bool go_back;

  OrderDetails({
    super.key,
    this.id,
    this.from_notification = false,
    this.go_back = true,
  });

  @override
  _OrderDetailsState createState() => _OrderDetailsState();
}

@pragma('vm:entry-point')
class _OrderDetailsState extends State<OrderDetails> {
  final ScrollController _mainScrollController = ScrollController();
  final _steps = [
    'pending',
    'confirmed',
    'on_delivery',
    'picked_up',
    'on_the_way',
    'delivered',
  ];

  final TextEditingController _refundReasonController = TextEditingController();
  bool _showReasonWarning = false;

  @pragma('vm:entry-point')
  static void downloadCallback(String id, int status, int progress) {
    final SendPort? send = IsolateNameServer.lookupPortByName(
      'downloader_send_port',
    );
    send?.send([id, status, progress]);
  }

  //init
  int _stepIndex = 0;
  final ReceivePort _port = ReceivePort();
  DetailedOrder? _orderDetails;
  final List<dynamic> _orderedItemList = [];
  bool _orderItemsInit = false;

  @override
  void initState() {
    fetchAll();

    var k = IsolateNameServer.registerPortWithName(
      _port.sendPort,
      'downloader_send_port',
    );

    _port.listen((dynamic data) {
      if (data[2] >= 100) {
        ToastComponent.showDialog("File has downloaded successfully.");
      }
      setState(() {});
    });

    FlutterDownloader.registerCallback(downloadCallback);

    super.initState();

    print(widget.id);
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _downloadInvoice(id) async {
    var folder = await createFolder();
    try {
      String? taskid = await FlutterDownloader.enqueue(
        url: "${AppConfig.BASE_URL}/invoice/download/$id",
        saveInPublicStorage: true,
        savedDir: folder,
        showNotification: true,
        headers: {
          "Authorization": "Bearer ${access_token.$}",
          "Currency-Code": SystemConfig.systemCurrency!.code!,
          "Currency-Exchange-Rate":
              SystemConfig.systemCurrency!.exchangeRate.toString(),
          "App-Language": app_language.$!,
          "System-Key": AppConfig.system_key,
        },
      );
    } on Exception catch (e) {
      print("e.toString()");
      print(e.toString());
      // TODO
    }
  }

  Future<String> createFolder() async {
    var mPath = "storage/emulated/0/Download/";
    if (Platform.isIOS) {
      var iosPath = await getApplicationDocumentsDirectory();
      mPath = iosPath.path;
    }
    // print("path = $mPath");
    final dir = Directory(mPath);

    var status = await Permission.storage.status;
    if (!status.isGranted) {
      await Permission.storage.request();
    }
    if ((await dir.exists())) {
      return dir.path;
    } else {
      await dir.create();
      return dir.path;
    }
  }

  fetchAll() {
    fetchOrderDetails();
    fetchOrderedItems();
  }

  fetchOrderDetails() async {
    var orderDetailsResponse = await OrderRepository().getOrderDetails(
      id: widget.id,
    );

    if (orderDetailsResponse.detailed_orders.length > 0) {
      _orderDetails = orderDetailsResponse.detailed_orders[0];
      setStepIndex(_orderDetails!.delivery_status);
    }

    setState(() {});
  }

  setStepIndex(key) {
    _stepIndex = _steps.indexOf(key);
    setState(() {});
  }

  fetchOrderedItems() async {
    var orderItemResponse = await OrderRepository().getOrderItems(
      id: widget.id,
    );
    _orderedItemList.addAll(orderItemResponse.ordered_items);
    _orderItemsInit = true;

    setState(() {});
  }

  reset() {
    _stepIndex = 0;
    _orderDetails = null;
    _orderedItemList.clear();
    _orderItemsInit = false;
    setState(() {});
  }

  Future<void> _onPageRefresh() async {
    reset();
    fetchAll();
  }

  _onPressCancelOrder(id) async {
    Loading.show(context);
    var response = await OrderRepository().cancelOrder(id: id);
    Loading.close();
    if (response.result) {
      _onPageRefresh();
    }
    ToastComponent.showDialog(response.message);
  }

  _onPressReorder(id) async {
    Loading.show(context);
    var response = await OrderRepository().reOrder(id: id);
    Loading.close();
    Widget success = SizedBox.shrink(), failed = SizedBox.shrink();
    print(response.successMsgs.toString());
    print(response.failedMsgs.toString());
    if (response.successMsgs!.isNotEmpty) {
      success = Text(
        response.successMsgs?.join("\n") ?? "",
        style: TextStyle(fontSize: 14, color: Colors.black),
      );
    }
    if (response.failedMsgs!.isNotEmpty) {
      failed = Text(
        response.failedMsgs?.join("\n") ?? "",
        style: TextStyle(fontSize: 14, color: MyTheme.accent_color),
      );
    }

    InfoDialog.show(
      title: LangText(context).local.info_ucf,
      content: SizedBox(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [success, SizedBox(height: 3), failed],
        ),
      ),
    );
  }

  _showCancelDialog(id) {
    return ConfirmDialog.show(
      context,
      title: "Please ensure us.",
      message: "Do you want to cancel this order?",
      yesText: "Yes",
      noText: "No",
      pressYes: () {
        _onPressCancelOrder(id);
      },
    );
  }

  _make_re_payment(amount) {
    String currencyPattern = r"^[A-Z]{3}(?:[,.]?)";
    String amountWithoutCountryCode = amount.replaceAll(
      RegExp(currencyPattern),
      "",
    );

    double convertToDouble(String amountStr) {
      String amountWithoutCurrency = amountStr.replaceAll(
        RegExp(currencyPattern),
        "",
      );

      try {
        return double.parse(
          amountWithoutCurrency.replaceAll(",", ""),
        ); // Replace comma with empty string
      } on FormatException catch (e) {
        print("Invalid double format: $e");
        return double.nan; // Or throw an exception if preferred
      }
    }

    double convertedAmount = convertToDouble(amount);
    print(convertedAmount);
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => Checkout(
              title: "Order Re Payment",
              rechargeAmount: convertedAmount,
              paymentFor: PaymentFor.OrderRePayment,
              packageId: 0,
              order_id: _orderDetails!.id,
            ),
      ),
    );
  }

  onPressOfflinePaymentButton() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          return Checkout(
            order_id: widget.id,
            title: AppLocalizations.of(context)!.checkout_ucf,
            list: "offline",
            paymentFor: PaymentFor.ManualPayment,
            //offLinePaymentFor: OffLinePaymentFor.Order,
            rechargeAmount: double.parse(
              _orderDetails!.plane_grand_total.toString(),
            ),
          );
        },
      ),
    ).then((value) {
      onPopped(value);
    });
  }

  onTapAskRefund(itemId, itemName, orderCode) {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, StateSetter setState) {
            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(horizontal: 10),
              contentPadding: EdgeInsets.only(
                top: 36.0,
                left: 36.0,
                right: 36.0,
                bottom: 2.0,
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                              AppLocalizations.of(context)!.product_name_ucf,
                              style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(
                              width: 225,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Text(
                                  itemName,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  style: TextStyle(
                                    color: MyTheme.font_grey,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                              AppLocalizations.of(context)!.order_code_ucf,
                              style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 12,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Text(
                                orderCode,
                                style: TextStyle(
                                  color: MyTheme.font_grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                              "${AppLocalizations.of(context)!.reason_ucf} *",
                              style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 12,
                              ),
                            ),
                            _showReasonWarning
                                ? Padding(
                                  padding: const EdgeInsets.only(left: 8.0),
                                  child: Text(
                                    AppLocalizations.of(
                                      context,
                                    )!.reason_cannot_be_empty,
                                    style: TextStyle(
                                      color: MyTheme.accent_color,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                                : Container(),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: SizedBox(
                          height: 55,
                          child: TextField(
                            controller: _refundReasonController,
                            autofocus: false,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            decoration: InputDecoration(
                              hintText:
                                  AppLocalizations.of(
                                    context,
                                  )!.enter_reason_ucf,
                              hintStyle: TextStyle(
                                fontSize: 12.0,
                                color: MyTheme.textfield_grey,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: MyTheme.textfield_grey,
                                  width: 0.5,
                                ),
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(8.0),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: MyTheme.textfield_grey,
                                  width: 1.0,
                                ),
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(8.0),
                                ),
                              ),
                              contentPadding: EdgeInsets.only(
                                left: 8.0,
                                top: 16.0,
                                bottom: 16.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: Btn.minWidthFixHeight(
                        minWidth: 75,
                        height: 30,
                        color: Color.fromRGBO(253, 253, 253, 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(
                            color: MyTheme.light_grey,
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.close_all_capital,
                          style: TextStyle(color: MyTheme.font_grey),
                        ),
                        onPressed: () {
                          _refundReasonController.clear();
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                      ),
                    ),
                    SizedBox(width: 1),
                    Padding(
                      padding: const EdgeInsets.only(right: 28.0),
                      child: Btn.minWidthFixHeight(
                        minWidth: 75,
                        height: 30,
                        color: MyTheme.accent_color,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(
                            color: MyTheme.light_grey,
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.submit_ucf,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () {
                          onPressSubmitRefund(itemId, setState);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  shoWReasonWarning(setState) {
    setState(() {
      _showReasonWarning = true;
    });
    Timer timer = Timer(Duration(seconds: 2), () {
      setState(() {
        _showReasonWarning = false;
      });
    });
  }

  onPressSubmitRefund(itemId, setState) async {
    var reason = _refundReasonController.text.toString();

    if (reason == "") {
      shoWReasonWarning(setState);
      return;
    }

    var refundRequestSendResponse = await RefundRequestRepository()
        .getRefundRequestSendResponse(id: itemId, reason: reason);

    if (refundRequestSendResponse.result == false) {
      ToastComponent.showDialog(refundRequestSendResponse.message);
      return;
    }

    Navigator.of(context, rootNavigator: true).pop();
    _refundReasonController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          refundRequestSendResponse.message,
          style: TextStyle(color: MyTheme.font_grey),
        ),
        backgroundColor: MyTheme.soft_accent_color,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: AppLocalizations.of(context)!.show_request_list_ucf,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) {
                  return RefundRequest();
                },
              ),
            ).then((value) {
              onPopped(value);
            });
          },
          textColor: MyTheme.accent_color,
          disabledTextColor: Colors.grey,
        ),
      ),
    );

    reset();
    fetchAll();
    setState(() {});
  }

  onPopped(value) async {
    reset();
    fetchAll();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {
        if (widget.from_notification || widget.go_back == false) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) {
                return Main();
              },
            ),
          );
          return Future<bool>.value(false);
        } else {
          return Future<bool>.value(true);
        }
      },
      child: Directionality(
        textDirection:
            app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: buildAppBar(context),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onPageRefresh,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 14.0),
                    child: Container(
                      decoration: BoxDecorations.buildBoxDecoration_with_shadow(
                        radius: 14,
                      ).copyWith(
                        border: Border.all(color: MyTheme.light_grey, width: 1),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14.0,
                        horizontal: 8.0,
                      ),
                      child:
                          _orderDetails != null
                              ? buildTimeLineTiles()
                              : buildTimeLineShimmer(),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 18.0,
                        right: 18.0,
                        bottom: 14.0,
                      ),
                      child:
                          _orderDetails != null
                              ? buildOrderInfoCard()
                              : ShimmerHelper().buildBasicShimmer(
                                height: 150.0,
                              ),
                    ),
                    if (_orderDetails != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 18.0,
                          right: 18.0,
                          bottom: 14.0,
                        ),
                        child: buildShippingAddressCard(),
                      ),
                    if (_orderDetails != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 18.0,
                          right: 18.0,
                          bottom: 14.0,
                        ),
                        child: buildActionButtons(),
                      ),
                  ]),
                ),
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 18.0,
                        right: 18.0,
                        bottom: 8.0,
                      ),
                      child: Row(
                        children: [
                          Text(
                            AppLocalizations.of(context)!.ordered_product_ucf,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Divider(
                              color: MyTheme.light_grey,
                              thickness: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 18.0,
                        right: 18.0,
                        bottom: 14.0,
                      ),
                      child:
                          _orderedItemList.isEmpty && _orderItemsInit
                              ? ShimmerHelper().buildBasicShimmer(height: 100.0)
                              : (_orderedItemList.isNotEmpty
                                  ? buildOrderdProductList()
                                  : SizedBox(
                                    height: 100,
                                    child: Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.ordered_product_ucf,
                                      style: TextStyle(
                                        color: MyTheme.font_grey,
                                      ),
                                    ),
                                  )),
                    ),
                  ]),
                ),
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 18.0,
                        right: 18.0,
                        bottom: 20.0,
                      ),
                      child:
                          _orderDetails != null
                              ? buildPaymentSummaryCard()
                              : ShimmerHelper().buildBasicShimmer(
                                height: 140.0,
                              ),
                    ),
                  ]),
                ),
                SliverList(
                  delegate: SliverChildListDelegate([
                    buildPaymentButtonSection(),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  buildPaymentSummaryCard() {
    if (_orderDetails == null) {
      return ShimmerHelper().buildBasicShimmer(height: 140.0);
    }
    return Container(
      decoration: BoxDecorations.buildBoxDecoration_with_shadow(radius: 14)
          .copyWith(border: Border.all(color: MyTheme.light_grey, width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context)!.payment_summary_ucf,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            _summaryRow(
              AppLocalizations.of(context)!.subtotal_ucf,
              convertPrice(_orderDetails!.subtotal!),
            ),
            _summaryRow(
              AppLocalizations.of(context)!.shipping_cost_ucf,
              convertPrice(_orderDetails!.shipping_cost!),
            ),
            _summaryRow(
              AppLocalizations.of(context)!.tax,
              convertPrice(_orderDetails!.tax!),
            ),
            _summaryRow(
              AppLocalizations.of(context)!.discount_ucf,
              convertPrice(_orderDetails!.coupon_discount!),
            ),
            Divider(color: MyTheme.medium_grey, thickness: 1, height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.grand_total_ucf,
                    style: TextStyle(
                      color: MyTheme.golden,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  convertPrice(_orderDetails!.grand_total!),
                  style: TextStyle(
                    color: MyTheme.golden,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  buildTimeLineShimmer() {
    return Row(
      children: List.generate(4, (i) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Column(
              children: [
                ShimmerHelper().buildBasicShimmer(height: 28, width: 28.0),
                SizedBox(height: 6),
                ShimmerHelper().buildBasicShimmer(height: 10, width: 48.0),
              ],
            ),
          ),
        );
      }),
    );
  }

  buildTimeLineTiles() {
    final steps = [
      {
        'icon': Icons.list_alt,
        'label': AppLocalizations.of(context)!.order_placed,
        'threshold': 0,
      },
      {
        'icon': Icons.thumb_up_sharp,
        'label': AppLocalizations.of(context)!.confirmed_ucf,
        'threshold': 1,
      },
      {
        'icon': Icons.local_shipping_outlined,
        'label': AppLocalizations.of(context)!.on_the_way_ucf,
        'threshold': 2,
      },
      {
        'icon': Icons.done_all,
        'label': AppLocalizations.of(context)!.delivered_ucf,
        'threshold': 5,
      },
    ];

    final reachedFlags =
        steps.map((s) => _stepIndex >= (s['threshold'] as int)).toList();
    final currentStepIndex = reachedFlags.lastIndexWhere((r) => r);

    List<Widget> children = [];
    for (int i = 0; i < steps.length; i++) {
      final reached = reachedFlags[i];
      final isCurrent = i == currentStepIndex && i != steps.length - 1;
      final color =
          !reached
              ? MyTheme.medium_grey
              : (isCurrent ? Colors.orange.shade700 : Colors.green);

      children.add(
        _timelineStep(
          icon: steps[i]['icon'] as IconData,
          label: steps[i]['label'] as String,
          reached: reached,
          color: color,
        ),
      );

      if (i != steps.length - 1) {
        final connectorReached = reachedFlags[i + 1];
        children.add(
          _timelineConnector(
            connectorReached ? Colors.green : MyTheme.light_grey,
          ),
        );
      }
    }

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  Widget _timelineStep({
    required IconData icon,
    required String label,
    required bool reached,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: reached ? color : Colors.white,
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(
            reached ? Icons.check : icon,
            color: reached ? Colors.white : color,
            size: 14,
          ),
        ),
        SizedBox(height: 4),
        SizedBox(
          width: 66,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: reached ? MyTheme.dark_font_grey : MyTheme.medium_grey,
              fontWeight: reached ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _timelineConnector(Color color) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: 13.0),
        child: Container(
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  buildOrderInfoCard() {
    return Container(
      decoration: BoxDecorations.buildBoxDecoration_with_shadow(radius: 14)
          .copyWith(border: Border.all(color: MyTheme.light_grey, width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _orderDetails!.code!,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _buildSmallOutlinedButton(
                  icon: Icons.file_download_outlined,
                  label: LangText(context).local.invoice_ucf,
                  onPressed: () {
                    _downloadInvoice(_orderDetails!.id);
                  },
                ),
                SizedBox(width: 8),
                _buildSmallOutlinedButton(
                  icon: Icons.refresh,
                  label: LangText(context).local.re_order_ucf,
                  onPressed: () {
                    _onPressReorder(_orderDetails!.id);
                  },
                ),
              ],
            ),
            SizedBox(height: 12),
            _infoRow(
              AppLocalizations.of(context)!.order_date_ucf,
              _orderDetails!.date!,
            ),
            _infoRow(
              AppLocalizations.of(context)!.payment_method_ucf,
              _orderDetails!.payment_type!,
            ),
            _infoRow(
              AppLocalizations.of(context)!.shipping_method_ucf,
              _orderDetails!.shipping_type_string!,
            ),
            SizedBox(height: 4),
            Row(
              children: [
                StatusBadge(
                  label: _orderDetails!.payment_status_string!,
                  color: StatusBadge.paymentColor(_orderDetails!.payment_status),
                ),
                SizedBox(width: 8),
                StatusBadge(
                  label: _orderDetails!.delivery_status_string!,
                  color: StatusBadge.deliveryColor(
                    _orderDetails!.delivery_status,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallOutlinedButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MyTheme.accent_color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: MyTheme.splash_screen_color),
            SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: MyTheme.splash_screen_color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  buildShippingAddressCard() {
    final isShipping = _orderDetails!.shipping_address != null;
    final rows = <Widget>[];

    if (isShipping) {
      final addr = _orderDetails!.shipping_address!;
      if (addr.name != null) {
        rows.add(_addressRow(Icons.person_outline, addr.name!));
      }
      if (addr.phone != null && addr.phone!.isNotEmpty) {
        rows.add(_addressRow(Icons.call_outlined, addr.phone!));
      }
      final locationParts =
          [addr.address, addr.city, addr.state, addr.country]
              .where((p) => p != null && p.isNotEmpty)
              .join(', ');
      if (locationParts.isNotEmpty) {
        rows.add(_addressRow(Icons.location_on_outlined, locationParts));
      }
      if (addr.postal_code != null && addr.postal_code!.isNotEmpty) {
        rows.add(
          _addressRow(
            Icons.markunread_mailbox_outlined,
            "${AppLocalizations.of(context)!.postal_code} ${addr.postal_code}",
          ),
        );
      }
      if (addr.email != null && addr.email!.isNotEmpty) {
        rows.add(_addressRow(Icons.email_outlined, addr.email!));
      }
    } else {
      final point = _orderDetails!.pickupPoint!;
      if (point.name != null) {
        rows.add(_addressRow(Icons.store_outlined, point.name!));
      }
      if (point.address != null && point.address!.isNotEmpty) {
        rows.add(_addressRow(Icons.location_on_outlined, point.address!));
      }
      if (point.phone != null && point.phone!.isNotEmpty) {
        rows.add(_addressRow(Icons.call_outlined, point.phone!));
      }
    }

    return Container(
      decoration: BoxDecorations.buildBoxDecoration_with_shadow(radius: 14)
          .copyWith(border: Border.all(color: MyTheme.light_grey, width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isShipping
                  ? AppLocalizations.of(context)!.shipping_address_ucf
                  : AppLocalizations.of(context)!.pickup_point_ucf,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _addressRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: MyTheme.font_grey),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: MyTheme.dark_font_grey, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  buildActionButtons() {
    if (_orderDetails!.delivery_status != "pending" ||
        _orderDetails!.payment_status != "unpaid") {
      return SizedBox.shrink();
    }
    return Column(
      children: [
        Btn.basic(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: EdgeInsets.symmetric(vertical: 12),
          minWidth: DeviceInfo(context).width,
          color: MyTheme.accent_color,
          onPressed: () {
            _make_re_payment(_orderDetails!.grand_total);
          },
          child: Text(
            LangText(context).local.make_payment_ucf,
            style: TextStyle(
              color: Colors.black,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: 10),
        Btn.basic(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: MyTheme.accent_color, width: 1),
          ),
          padding: EdgeInsets.symmetric(vertical: 12),
          minWidth: DeviceInfo(context).width,
          color: Colors.white,
          onPressed: () {
            _showCancelDialog(_orderDetails!.id);
          },
          child: Text(
            LangText(context).local.cancel_order_ucf,
            style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // The API only returns the line total in "price", so the unit price is
  // calculated as line total / quantity, keeping the server's symbol,
  // position and number of decimals.
  String _quantityTimesUnitPrice(OrderItem item) {
    final int quantity = item.quantity ?? 0;
    final String? linePrice = item.price;
    if (quantity <= 0 || linePrice == null) return "${item.quantity ?? ''}";
    final RegExpMatch? match =
        RegExp(r"[0-9][0-9,]*(\.[0-9]+)?").firstMatch(linePrice);
    if (match == null) return "$quantity";
    final String numberText = match.group(0)!;
    final double? total = double.tryParse(numberText.replaceAll(",", ""));
    if (total == null) return "$quantity";
    final int decimals = match.group(1) != null ? match.group(1)!.length - 1 : 0;
    final String unit = numberText.contains(",")
        ? NumberFormat.decimalPatternDigits(locale: "en", decimalDigits: decimals)
            .format(total / quantity)
        : (total / quantity).toStringAsFixed(decimals);
    return "$quantity × ${convertPrice(linePrice.replaceFirst(numberText, unit))}";
  }

  buildOrderedProductItemsCard(index) {
    return Container(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: MyTheme.light_grey,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                color: MyTheme.medium_grey,
                size: 20,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      _orderedItemList[index].product_name,
                      maxLines: 2,
                      style: TextStyle(color: MyTheme.font_grey),
                    ),
                  ),
                  if (_orderedItemList[index].variation != null &&
                      _orderedItemList[index].variation != "")
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        _orderedItemList[index].variation,
                        style: TextStyle(
                          color: MyTheme.font_grey,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Text(
                          _quantityTimesUnitPrice(_orderedItemList[index]),
                          style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Spacer(),
                        Text(
                          convertPrice(_orderedItemList[index].price),
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _orderedItemList[index].refund_section &&
                          _orderedItemList[index].refund_button
                      ? InkWell(
                        onTap: () {
                          onTapAskRefund(
                            _orderedItemList[index].id,
                            _orderedItemList[index].product_name,
                            _orderDetails!.code,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.ask_for_refund_ucf,
                                style: TextStyle(
                                  color: MyTheme.accent_color,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 2.0),
                                child: Icon(
                                  Icons.rotate_left,
                                  color: MyTheme.accent_color,
                                  size: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      : Container(),
                  _orderedItemList[index].refund_section &&
                          _orderedItemList[index].refund_label != ""
                      ? Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.refund_status_ucf,
                                style: TextStyle(color: MyTheme.font_grey),
                              ),
                              Text(
                                _orderedItemList[index].refund_label,
                                style: TextStyle(
                                  color: getRefundRequestLabelColor(
                                    _orderedItemList[index]
                                        .refund_request_status,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                      : Container(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  getRefundRequestLabelColor(status) {
    if (status == 0) {
      return Colors.blue;
    } else if (status == 2) {
      return Colors.orange;
    } else if (status == 1) {
      return Colors.green;
    } else {
      return MyTheme.font_grey;
    }
  }

  buildOrderdProductList() {
    return Container(
      decoration: BoxDecorations.buildBoxDecoration_with_shadow(radius: 14)
          .copyWith(border: Border.all(color: MyTheme.light_grey, width: 1)),
      child: SingleChildScrollView(
        child: ListView.separated(
          separatorBuilder:
              (context, index) => Divider(color: MyTheme.light_grey),
          itemCount: _orderedItemList.length,
          scrollDirection: Axis.vertical,
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return buildOrderedProductItemsCard(index);
          },
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      // centerTitle: true,
      leading: Builder(
        builder:
            (context) => IconButton(
              icon: Icon(CupertinoIcons.arrow_left, color: MyTheme.dark_grey),
              onPressed: () {
                if (widget.from_notification || widget.go_back == false) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) {
                        return Main();
                      },
                    ),
                  );
                } else {
                  return Navigator.of(context).pop();
                }
              },
            ),
      ),
      title: Text(
        AppLocalizations.of(context)!.order_details_ucf,
        style: TextStyle(
          fontSize: 18,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
      actions: [
        IconButton(
          icon: Icon(CupertinoIcons.xmark, color: MyTheme.dark_grey),
          onPressed: () {
            // Go straight to Home (a fresh Main starts on the Home tab) and
            // clear the stack, whether opened from the list or a notification.
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => Main()),
              (route) => false,
            );
          },
        ),
      ],
    );
  }

  buildPaymentButtonSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _orderDetails != null && _orderDetails!.manually_payable!
              ? Btn.basic(
                color: MyTheme.soft_accent_color,
                child: Text(
                  AppLocalizations.of(context)!.make_offline_payment_ucf,
                  style: TextStyle(color: MyTheme.font_grey),
                ),
                onPressed: () {
                  onPressOfflinePaymentButton();
                },
              )
              : Container(),
        ],
      ),
    );
  }

}
