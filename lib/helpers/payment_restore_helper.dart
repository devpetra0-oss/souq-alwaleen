import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/order_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/cart.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_list.dart';
import 'package:flutter/material.dart';

/// Shared "payment was not completed" flow for gateway screens.
///
/// /order/store has already created the order (and emptied the cart) when a
/// gateway fails, so this refills the cart from that order with /re-order/{id},
/// shows a dialog the user must close, then clears the stack above the first
/// route and opens a fresh Cart (restored) or Orders (nothing restored).
/// The unpaid order is NOT cancelled; it stays in Orders.
class PaymentRestoreHelper {
  static bool _running = false;

  static Future<void> restoreCartAfterFailedPayment(
    BuildContext context, {
    required double? checkoutTotal,
    int? combinedOrderId,
  }) async {
    if (_running) return; // guard against double calls
    _running = true;

    try {
      final navigator = Navigator.of(context);
      final l10n = AppLocalizations.of(context)!;

      bool restoredSome = false;
      bool someFailed = false;
      try {
        final int? orderId =
            await _findJustCreatedOrderId(checkoutTotal, combinedOrderId);
        if (orderId != null) {
          final response = await OrderRepository().reOrder(id: orderId);
          restoredSome = (response.successMsgs ?? []).isNotEmpty;
          someFailed = (response.failedMsgs ?? []).isNotEmpty;
        }
      } catch (_) {
        // Fall through: no restore, the user is sent to Orders below.
      }

      final String message;
      if (restoredSome) {
        message = someFailed
            ? "${l10n.payment_failed_cart_restored}\n${l10n.payment_failed_some_items_not_added}"
            : l10n.payment_failed_cart_restored;
      } else {
        message = l10n.payment_failed_see_orders;
      }

      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            content: Text(message, style: const TextStyle(fontSize: 14)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.ok),
              ),
            ],
          ),
        );
      }

      // Replace everything above the first route (PayPal, checkout, shipping,
      // ...) so no stale screen built from the emptied cart stays in the stack.
      // A fresh Cart reloads its items, totals and the cart count badge.
      if (restoredSome) {
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => Cart(has_bottomnav: false)),
          (route) => route.isFirst,
        );
      } else {
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => OrderList(from_checkout: true)),
          (route) => route.isFirst,
        );
      }
    } finally {
      _running = false;
    }
  }

  /// No API links combined_order_id to an order id, so match the order that
  /// was just created: the newest order must be unpaid, pending, have the same
  /// total as the checkout and (if its date can be read) be dated today.
  /// Returns null when there is no confident match.
  static Future<int?> _findJustCreatedOrderId(
    double? checkoutTotal,
    int? combinedOrderId,
  ) async {
    if (checkoutTotal == null) return null;
    final res = await OrderRepository().getOrderList(page: 1);
    final orders = res.orders;
    if (orders == null || orders.isEmpty) return null;
    final order = orders.first;

    // The server returns display strings ("Un-Paid", "Pending"), so compare
    // normalized values (lowercase, without "-", "_" or spaces).
    if (_norm(order.payment_status) != "unpaid" ||
        _norm(order.delivery_status) != "pending") {
      return null;
    }
    if (_isDatedOtherDay(order.date)) return null;

    // "SAR31.60" / "SAR 1,234.50": drop thousand separators, take the number.
    final String? digits = RegExp(r'\d+(?:\.\d+)?')
        .firstMatch((order.grand_total ?? '').replaceAll(',', ''))
        ?.group(0);
    final double? orderTotal = digits == null ? null : double.tryParse(digits);
    if (orderTotal == null || (orderTotal - checkoutTotal).abs() > 0.01) {
      return null;
    }
    return order.id;
  }

  static String _norm(String? v) =>
      (v ?? '').toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');

  // The list only gives a date (no time), so a 10-minute window can't be
  // checked. Reject only when the date is readable and is not today.
  static bool _isDatedOtherDay(String? date) {
    if (date == null) return false;
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final today = [
      "${two(now.day)}-${two(now.month)}-${now.year}",
      "${now.year}-${two(now.month)}-${two(now.day)}",
      "${two(now.day)}/${two(now.month)}/${now.year}",
    ];
    if (today.any(date.contains)) return false;
    final readable = RegExp(r'\d{1,4}[-/]\d{1,2}[-/]\d{1,4}').hasMatch(date);
    return readable;
  }
}
