import 'package:active_ecommerce_cms_demo_app/custom/device_info.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/notification_repository.dart';
import 'package:flutter/material.dart';

import '../../custom/loading.dart';
import '../../custom/toast_component.dart';
import '../../helpers/shimmer_helper.dart';
import '../../my_theme.dart';
import 'widgets/notification_card.dart';

class NotificationList extends StatefulWidget {
  const NotificationList({super.key});

  @override
  State<NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends State<NotificationList> {
  List<dynamic> _notificationList = [];
  bool _isFetching = true;
  List<String> notificationIds = [];
  bool isAllSelected = false;

  fetch() async {
    var notificationResponse =
        await NotificationRepository().getAllNotification();
    _notificationList.addAll(notificationResponse.data as Iterable);
    _isFetching = false;
    setState(() {});
  }

  cleanAll() {
    _isFetching = true;
    notificationIds = [];
    _notificationList = [];
    isAllSelected = false;
    setState(() {});
  }

  resetAll() {
    cleanAll();
    fetch();
  }

  Future<void> _deleteSelected() async {
    if (notificationIds.isEmpty) {
      ToastComponent.showDialog(
        LangText(context).local.nothing_selected,
      );
      return;
    }
    Loading.show(context);
    var notificationResponse =
        await NotificationRepository().notificationBulkDelete(
      notificationIds,
    );
    Loading.close();
    if (notificationResponse.result) {
      ToastComponent.showDialog(notificationResponse.message);
      resetAll();
    }
  }

  Future<void> _deleteAll() async {
    if (_notificationList.isEmpty) return;
    final allIds = _notificationList.map((n) => n.id as String).toList();
    Loading.show(context);
    var notificationResponse =
        await NotificationRepository().notificationBulkDelete(allIds);
    Loading.close();
    if (notificationResponse.result) {
      ToastComponent.showDialog(notificationResponse.message);
      resetAll();
    }
  }

  void _onNotificationDeleted(String id) {
    setState(() {
      _notificationList.removeWhere((n) => n.id == id);
      notificationIds.remove(id);
    });
  }

  @override
  void initState() {
    fetch();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: MyTheme.white,
        iconTheme: IconThemeData(color: MyTheme.dark_grey),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LangText(context).local.notification_ucf,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: MyTheme.dark_font_grey),
            ),
            PopupMenuButton<int>(
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 1,
                  child: Text(LangText(context).local.delete_selection),
                ),
                PopupMenuItem(
                  value: 2,
                  child: Text(LangText(context).local.delete_all_ucf),
                ),
              ],
              onSelected: (value) {
                if (value == 1) {
                  _deleteSelected();
                } else if (value == 2) {
                  _deleteAll();
                }
              },
            )
          ],
        ),
      ),
      bottomNavigationBar: _buildSelectionToolbar(),
      body: SafeArea(
          child: _isFetching == false
              ? buildShowNotificationSection()
              : ShimmerHelper().buildListShimmer(
                  item_count: 10,
                  item_height: 60.0,
                )),
    );
  }

  Widget? _buildSelectionToolbar() {
    if (notificationIds.isEmpty) return null;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Row(
            children: [
              Text(
                "${notificationIds.length} ${LangText(context).local.selected_ucf}",
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Spacer(),
              TextButton.icon(
                onPressed: _deleteSelected,
                icon: Icon(Icons.delete_outline, color: Colors.red),
                label: Text(
                  LangText(context).local.delete_selection,
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  buildShowNotificationSection() {
    return Container(
        padding: EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _notificationList.isNotEmpty
                ? SizedBox(
                    height: 50,
                    width: DeviceInfo(context).width,
                    child: CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        LangText(context).local.select_all,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      value: isAllSelected,
                      onChanged: (bool? value) {
                        setState(() {
                          isAllSelected = value!;
                          for (var notification in _notificationList) {
                            notification.isChecked = isAllSelected;

                            if (isAllSelected) {
                              notificationIds.add(notification.id);
                            } else {
                              notificationIds = [];
                            }
                          }
                        });
                      },
                    ),
                  )
                : SizedBox.shrink(),
            _notificationList.isNotEmpty
                ? Flexible(
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _notificationList.length,
                      separatorBuilder: (BuildContext context, int index) =>
                          const SizedBox(
                        height: 10,
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        return NotificationListCard(
                          id: _notificationList[index].id!,
                          type: _notificationList[index].type!,
                          status: _notificationList[index].data!.status,
                          orderId: _notificationList[index].data!.orderId,
                          orderCode: _notificationList[index].data!.orderCode,
                          notificationText:
                              _notificationList[index].notificationText,
                          link: _notificationList[index].data!.link,
                          dateTime: _notificationList[index].date,
                          image: _notificationList[index].image,
                          // for all checked
                          isChecked: _notificationList[index].isChecked,
                          onSelect: (String id, bool isChecked) {
                            setState(() {
                              _notificationList[index].isChecked = isChecked;
                            });
                            if (isChecked) {
                              notificationIds.add(id);
                            } else {
                              notificationIds.remove(id);
                            }
                          },
                          onDeleted: _onNotificationDeleted,
                        );
                      },
                    ),
                  )
                : Expanded(child: _buildEmptyState()),
          ],
        ));
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none,
              size: 56,
              color: MyTheme.medium_grey,
            ),
            SizedBox(height: 14),
            Text(
              LangText(context).local.no_notification_ucf,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 6),
            Text(
              LangText(context).local.no_notification_subtitle_ucf,
              textAlign: TextAlign.center,
              style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
