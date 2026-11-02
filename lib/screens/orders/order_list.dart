import 'package:active_ecommerce_cms_demo_app/custom/box_decorations.dart';
import 'package:active_ecommerce_cms_demo_app/custom/status_badge.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/order_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_details.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart' as intl;
import 'package:one_context/one_context.dart';
import 'package:shimmer/shimmer.dart';

class PaymentStatus {
  String option_key;
  String name;

  PaymentStatus(this.option_key, this.name);

  static List<PaymentStatus> getPaymentStatusList() {
    return <PaymentStatus>[
      PaymentStatus('', AppLocalizations.of(OneContext().context!)!.all_ucf),
      PaymentStatus(
        'paid',
        AppLocalizations.of(OneContext().context!)!.paid_ucf,
      ),
      PaymentStatus(
        'unpaid',
        AppLocalizations.of(OneContext().context!)!.unpaid_ucf,
      ),
    ];
  }
}

class DeliveryStatus {
  String option_key;
  String name;

  DeliveryStatus(this.option_key, this.name);

  static List<DeliveryStatus> getDeliveryStatusList() {
    return <DeliveryStatus>[
      DeliveryStatus('', AppLocalizations.of(OneContext().context!)!.all_ucf),
      DeliveryStatus(
        'confirmed',
        AppLocalizations.of(OneContext().context!)!.confirmed_ucf,
      ),
      DeliveryStatus(
        'on_the_way',
        AppLocalizations.of(OneContext().context!)!.on_the_way_ucf,
      ),
      DeliveryStatus(
        'delivered',
        AppLocalizations.of(OneContext().context!)!.delivered_ucf,
      ),
    ];
  }
}

class OrderList extends StatefulWidget {
  const OrderList({super.key, this.from_checkout = false});
  final bool from_checkout;

  @override
  _OrderListState createState() => _OrderListState();
}

class _OrderListState extends State<OrderList> {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _xcrollController = ScrollController();

  final List<PaymentStatus> _paymentStatusList = PaymentStatus.getPaymentStatusList();
  final List<DeliveryStatus> _deliveryStatusList =
      DeliveryStatus.getDeliveryStatusList();

  PaymentStatus? _selectedPaymentStatus;
  DeliveryStatus? _selectedDeliveryStatus;

  //------------------------------------
  final List<dynamic> _orderList = [];
  bool _isInitial = true;
  int _page = 1;
  int? _totalData = 0;
  bool _showLoadingContainer = false;
  String _defaultPaymentStatusKey = '';
  String _defaultDeliveryStatusKey = '';

  @override
  void initState() {
    init();
    super.initState();

    fetchData();

    _xcrollController.addListener(() {
      if (_xcrollController.position.pixels ==
          _xcrollController.position.maxScrollExtent) {
        setState(() {
          _page++;
        });
        _showLoadingContainer = true;
        fetchData();
      }
    });
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _scrollController.dispose();
    _xcrollController.dispose();
    super.dispose();
  }

  init() {
    _selectedPaymentStatus = _paymentStatusList.firstWhere(
      (item) => item.option_key == _defaultPaymentStatusKey,
      orElse: () => _paymentStatusList.first,
    );

    _selectedDeliveryStatus = _deliveryStatusList.firstWhere(
      (item) => item.option_key == _defaultDeliveryStatusKey,
      orElse: () => _deliveryStatusList.first,
    );
  }

  reset() {
    _orderList.clear();
    _isInitial = true;
    _page = 1;
    _totalData = 0;
    _showLoadingContainer = false;
  }

  resetFilterKeys() {
    _defaultPaymentStatusKey = '';
    _defaultDeliveryStatusKey = '';

    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    resetFilterKeys();
    init();
    setState(() {});
    fetchData();
  }

  fetchData() async {
    try {
      var orderResponse = await OrderRepository().getOrderList(
        page: _page,
        payment_status: _selectedPaymentStatus?.option_key ?? '',
        delivery_status: _selectedDeliveryStatus?.option_key ?? '',
      );
      if (!mounted) return;
      if (orderResponse.orders != null) {
        _orderList.addAll(orderResponse.orders!);
      }
      _isInitial = false;
      _totalData = orderResponse.meta?.total ?? 0;
      _showLoadingContainer = false;
    } catch (_) {
      if (!mounted) return;
      _isInitial = false;
      _showLoadingContainer = false;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {
        if (widget.from_checkout) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => Main()),
            (Route<dynamic> route) => false,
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
          backgroundColor: MyTheme.mainColor,
          appBar: buildAppBar(context),
          body: Stack(
            children: [
              buildOrderListList(),
              Align(
                alignment: Alignment.bottomCenter,
                child: buildLoadingContainer(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Container buildLoadingContainer() {
    return Container(
      height: _showLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(
          _totalData == _orderList.length
              ? AppLocalizations.of(context)!.no_more_orders_ucf
              : AppLocalizations.of(context)!.loading_more_orders_ucf,
        ),
      ),
    );
  }

  buildBottomAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 0),
      child: Row(
        children: [
          Expanded(
            child: buildFilterChip(
              label: AppLocalizations.of(context)!.payment_status_ucf,
              valueLabel:
                  _selectedPaymentStatus?.name ??
                  AppLocalizations.of(context)!.all_ucf,
              onTap: () => showPaymentStatusFilterSheet(context),
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: buildFilterChip(
              label: AppLocalizations.of(context)!.delivery_status_ucf,
              valueLabel:
                  _selectedDeliveryStatus?.name ??
                  AppLocalizations.of(context)!.all_ucf,
              onTap: () => showDeliveryStatusFilterSheet(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilterChip({
    required String label,
    required String valueLabel,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: MyTheme.light_grey,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Flexible(
              child: Text(
                "$label: ",
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: MyTheme.font_grey, fontSize: 12),
              ),
            ),
            Flexible(
              child: Text(
                valueLabel,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.expand_more, color: MyTheme.font_grey, size: 16),
          ],
        ),
      ),
    );
  }

  showPaymentStatusFilterSheet(BuildContext context) {
    showFilterSheet<PaymentStatus>(
      context: context,
      title: AppLocalizations.of(context)!.payment_status_ucf,
      options: _paymentStatusList,
      selected: _selectedPaymentStatus,
      labelOf: (option) => option.name,
      onSelect: (option) {
        setState(() {
          _selectedPaymentStatus = option;
        });
        reset();
        fetchData();
      },
    );
  }

  showDeliveryStatusFilterSheet(BuildContext context) {
    showFilterSheet<DeliveryStatus>(
      context: context,
      title: AppLocalizations.of(context)!.delivery_status_ucf,
      options: _deliveryStatusList,
      selected: _selectedDeliveryStatus,
      labelOf: (option) => option.name,
      onSelect: (option) {
        setState(() {
          _selectedDeliveryStatus = option;
        });
        reset();
        fetchData();
      },
    );
  }

  showFilterSheet<T>({
    required BuildContext context,
    required String title,
    required List<T> options,
    required T? selected,
    required String Function(T) labelOf,
    required void Function(T) onSelect,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: Text(
                  title,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...options.map((option) {
                final bool isSelected = option == selected;
                return ListTile(
                  title: Text(
                    labelOf(option),
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  trailing:
                      isSelected
                          ? Icon(Icons.check, color: MyTheme.accent_color)
                          : null,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelect(option);
                  },
                );
              }),
              SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  buildAppBar(BuildContext context) {
    return PreferredSize(
      preferredSize: Size.fromHeight(108.0),
      child: AppBar(
        centerTitle: false,
        backgroundColor: MyTheme.mainColor,
        scrolledUnderElevation: 0.0,
        automaticallyImplyLeading: false,
        actions: [Container()],
        elevation: 0.0,
        titleSpacing: 0,
        flexibleSpace: Padding(
          padding: const EdgeInsets.fromLTRB(0.0, 16.0, 0.0, 0.0),
          child: Column(
            children: [
              Padding(
                padding:
                    MediaQuery.of(context).viewPadding.top >
                            30 //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                        ? const EdgeInsets.only(top: 36.0, bottom: 10.0)
                        : const EdgeInsets.only(top: 14.0, bottom: 10.0),
                child: buildTopAppBarContainer(),
              ),
              buildBottomAppBar(context),
            ],
          ),
        ),
      ),
    );
  }

  Container buildTopAppBarContainer() {
    return Container(
      child: Row(
        children: [
          Builder(
            builder:
                (context) => IconButton(
                  padding: EdgeInsets.zero,
                  icon: UsefulElements.backIcon(context),
                  onPressed: () {
                    if (widget.from_checkout) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (context) {
                            return Main();
                          },
                        ),
                        (Route<dynamic> route) => false,
                      );
                    } else {
                      return Navigator.of(context).pop();
                    }
                  },
                ),
          ),
          Text(
            AppLocalizations.of(context)!.purchase_history_ucf,
            style: TextStyle(
              fontSize: 16,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  buildOrderListList() {
    if (_isInitial && _orderList.isEmpty) {
      return SingleChildScrollView(
        child: ListView.builder(
          controller: _scrollController,
          itemCount: 10,
          scrollDirection: Axis.vertical,
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18.0,
                vertical: 14.0,
              ),
              child: Shimmer.fromColors(
                baseColor: MyTheme.shimmer_base,
                highlightColor: MyTheme.shimmer_highlighted,
                child: Container(
                  height: 75,
                  width: double.infinity,
                  color: Colors.white,
                ),
              ),
            );
          },
        ),
      );
    } else if (_orderList.isNotEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        displacement: 0,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          controller: _xcrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: ListView.separated(
            separatorBuilder: (context, index) => SizedBox(height: 14),
            padding: const EdgeInsets.only(
              left: 18,
              right: 18,
              top: 10,
              bottom: 0,
            ),
            itemCount: _orderList.length,
            scrollDirection: Axis.vertical,
            physics: NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) {
                        return OrderDetails(id: _orderList[index].id);
                      },
                    ),
                  );
                },
                child: buildOrderListItemCard(index),
              );
            },
          ),
        ),
      );
    } else if (_totalData == 0) {
      return buildEmptyState();
    } else {
      return Container(); // should never be happening
    }
  }

  Widget buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: MyTheme.medium_grey,
            ),
            SizedBox(height: 14),
            Text(
              AppLocalizations.of(context)!.no_purchase_history_yet_ucf,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 6),
            Text(
              AppLocalizations.of(context)!.start_shopping_to_see_your_orders_here,
              textAlign: TextAlign.center,
              style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  String _shortOrderNumber(String code) {
    final parts = code.split('-');
    return parts.length > 1 ? parts.last : code;
  }

  String _formatOrderDate(String rawDate) {
    try {
      return intl.DateFormat(
        'd MMM yyyy',
      ).format(intl.DateFormat('dd-MM-yyyy').parseStrict(rawDate));
    } catch (_) {
      return rawDate;
    }
  }

  buildOrderListItemCard(int index) {
    final order = _orderList[index];
    return Container(
      decoration: BoxDecorations.buildBoxDecoration_with_shadow(
        radius: 14,
      ).copyWith(border: Border.all(color: MyTheme.light_grey, width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    "${AppLocalizations.of(context)!.order_ucf} ${_shortOrderNumber(order.code)}",
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  convertPrice(order.grand_total),
                  style: TextStyle(
                    color: MyTheme.accent_color,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4.0, bottom: 10.0),
              child: Text(
                _formatOrderDate(order.date),
                style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Row(
              children: [
                StatusBadge(
                  label: order.payment_status_string,
                  color: StatusBadge.paymentColor(order.payment_status),
                ),
                SizedBox(width: 8),
                StatusBadge(
                  label: order.delivery_status_string,
                  color: StatusBadge.deliveryColor(order.delivery_status),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
