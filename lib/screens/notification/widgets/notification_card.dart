import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../app_config.dart';
import '../../../custom/box_decorations.dart';
import '../../../custom/device_info.dart';
import '../../../custom/lang_text.dart';
import '../../../repositories/notification_repository.dart';
import '../../orders/order_details.dart';

class NotificationListCard extends StatefulWidget {
  final String? id;
  final String? type;
  final int? orderId;
  final String? orderCode;
  final String? status;
  final String? notificationText;
  final dynamic link;
  final String? dateTime;
  final String? image;
  final bool? isChecked;
  final Function(String, bool) onSelect;
  final Function(String) onDeleted;
  const NotificationListCard(
      {super.key,
      this.id,
      this.isChecked,
      this.type,
      this.orderId,
      this.orderCode,
      this.status,
      this.notificationText,
      this.link = '',
      this.dateTime,
      required this.onSelect,
      required this.onDeleted,
      this.image});

  @override
  State<NotificationListCard> createState() => _NotificationListCardState();
}

class _NotificationListCardState extends State<NotificationListCard> {
  bool get _isOrderNotification =>
      widget.type == "App\\Notifications\\OrderNotification";

  _onTap(context) {
    if (widget.type == "App\\Notifications\\CustomNotification") {
      var url = widget.link?.split(AppConfig.DOMAIN_PATH).last ?? "";
      GoRouter.of(context).go(url);
    }

    if (_isOrderNotification) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => OrderDetails(
                    id: widget.orderId,
                  )));
    }
  }

  IconData get _typeIcon {
    if (!_isOrderNotification) return Icons.campaign_outlined;
    final status = (widget.status ?? '').toLowerCase();
    if (status.contains('cancel')) return Icons.cancel_outlined;
    if (status.contains('deliver')) return Icons.inventory_2_outlined;
    if (status.contains('way') || status.contains('ship')) {
      return Icons.local_shipping_outlined;
    }
    if (status.contains('confirm')) return Icons.thumb_up_alt_outlined;
    if (status.contains('pay')) return Icons.payments_outlined;
    return Icons.shopping_bag_outlined;
  }

  Color get _typeColor {
    if (!_isOrderNotification) return Colors.purple;
    final status = (widget.status ?? '').toLowerCase();
    if (status.contains('cancel')) return Colors.red;
    if (status.contains('deliver')) return Colors.green;
    if (status.contains('way') || status.contains('ship')) {
      return Colors.orange;
    }
    if (status.contains('confirm') || status.contains('pay')) {
      return Colors.blue;
    }
    return Colors.green;
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    try {
      final parsed = intl.DateFormat('MMMM d, yyyy, h:mm a').parseStrict(raw);
      return intl.DateFormat('d MMM yyyy • h:mm a').format(parsed);
    } catch (_) {
      return raw;
    }
  }

  Future<void> _onDismissed() async {
    await NotificationRepository().notificationBulkDelete([widget.id]);
    widget.onDeleted(widget.id!);
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(widget.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _onDismissed(),
      background: SizedBox.shrink(),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 24),
        margin: EdgeInsets.symmetric(horizontal: 16.0),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: GestureDetector(
        onTap: () => _onTap(context),
        child: Container(
          decoration: BoxDecorations.buildBoxDecoration_with_shadow(radius: 12)
              .copyWith(
                  border: Border.all(color: MyTheme.light_grey, width: 1)),
          margin: EdgeInsets.symmetric(horizontal: 16.0),
          width: DeviceInfo(context).width,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  activeColor: MyTheme.accent_color,
                  value: widget.isChecked,
                  onChanged: (value) {
                    widget.onSelect(widget.id!, value ?? false);
                  },
                ),
                SizedBox(width: 6),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_typeIcon, color: _typeColor, size: 20),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.type ==
                          "App\\Notifications\\CustomNotification")
                        Text(
                          "${widget.notificationText}",
                          style: TextStyle(
                              color:
                                  (widget.link != '' && widget.link != null)
                                      ? MyTheme.accent_color
                                      : MyTheme.dark_font_grey,
                              fontSize: 15,
                              fontWeight: FontWeight.w600),
                        ),
                      if (_isOrderNotification)
                        RichText(
                          text: TextSpan(
                            text: LangText(context).local.your_order,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            children: <TextSpan>[
                              TextSpan(
                                text: "${widget.orderCode}",
                                style: TextStyle(
                                    color: MyTheme.dark_font_grey,
                                    fontWeight: FontWeight.w700),
                              ),
                              TextSpan(
                                text:
                                    '${LangText(context).local.has_been}${widget.status}.',
                                style: TextStyle(fontWeight: FontWeight.w400),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(height: 4),
                      Text(
                        _formatDate(widget.dateTime),
                        style: TextStyle(
                            color: MyTheme.medium_grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
