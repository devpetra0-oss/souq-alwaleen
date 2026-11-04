import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_add_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_count_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_delete_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_process_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_summary_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/middlewares/banned_user.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/api-request.dart';

// TEMPORARY [CART] debug helper: never prints the purchase code value, and
// shows the identity (user_id / temp_user_id) used for the request.
void _cartLog(String name, String url, String request, http.Response r) {
  debugPrint("[CART] RAW $name url=$url "
      "request=${request.replaceAll(AppConfig.purchase_code, '<hidden>')} "
      "logged_in=${is_logged_in.$} guest_checkout=${guest_checkout_status.$} "
      "status=${r.statusCode} body=${r.body}");
}

class CartRepository {
  // get cart list
  Future<dynamic> getCartResponseList(
    int? uid,
  ) async {
    await AuthHelper().ensureUserReady();
    String url = ("${AppConfig.BASE_URL}/carts");
    String postBody;

    if (guest_checkout_status.$ && !is_logged_in.$) {
      postBody = jsonEncode({"temp_user_id": temp_user_id.$});
    } else {
      postBody = jsonEncode({"user_id": user_id.$});
    }

    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: postBody,
        middleware: BannedUser());

    _cartLog("/carts", url, postBody, response);
    return cartResponseFromJson(response.body);
  }

  // cart count
  Future<dynamic> getCartCount() async {
    await AuthHelper().ensureUserReady();
    String postBody;
    if (guest_checkout_status.$ && !is_logged_in.$) {
      postBody = jsonEncode({"temp_user_id": temp_user_id.$});
    } else {
      postBody = jsonEncode({"user_id": user_id.$});
    }

    // if (guest_checkout_status.$ && !is_logged_in.$) {
    // var postBody = jsonEncode({"temp_user_id": temp_user_id.$});
    String url = ("${AppConfig.BASE_URL}/cart-count");
    final response = await ApiRequest.post(
      url: url,
      headers: {
        "Content-Type": "application/json",
        "App-Language": app_language.$!,
      },
      body: postBody,
    );

    _cartLog("/cart-count", url, postBody, response);
    return cartCountResponseFromJson(response.body);
  }

  // cart item delete
  Future<dynamic> getCartDeleteResponse(int cartId) async {
    String url = "${AppConfig.BASE_URL}/carts/$cartId";

    final response = await ApiRequest.delete(
      url: url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!,
      },
      middleware: BannedUser(),
    );

    if (response.statusCode == 200) {
      return cartDeleteResponseFromJson(response.body);
    } else {
      throw Exception("Failed to delete item: ${response.body}");
    }
  }

  // cart process
  Future<dynamic> getCartProcessResponse(
      String cartIds, String cartQuantities) async {
    var postBody = jsonEncode(
        {"cart_ids": cartIds, "cart_quantities": cartQuantities});

    String url = ("${AppConfig.BASE_URL}/carts/process");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!
        },
        body: postBody,
        middleware: BannedUser());
    return cartProcessResponseFromJson(response.body);
  }

  // cart add
  Future<dynamic> getCartAddResponse(
      int? id, String? variant, int? userId, int? quantity) async {
    await AuthHelper().ensureUserReady();
    // The id may have been refreshed while waiting; never send a stale 0.
    if (is_logged_in.$ == true) userId = user_id.$;
    String postBody;

    if (guest_checkout_status.$ && !is_logged_in.$) {
      postBody = jsonEncode({
        "id": "$id",
        "variant": variant,
        "quantity": "$quantity",
        "cost_matrix": AppConfig.purchase_code,
        "temp_user_id": temp_user_id.$
      });
    }
    else {
      postBody = jsonEncode({
        "id": "$id",
        "variant": variant,
        "user_id": "$userId",
        "quantity": "$quantity",
        "cost_matrix": AppConfig.purchase_code,
      });
    }
    // String url = ("${AppConfig.BASE_URL}/carts/add");
    String url = ("${AppConfig.BASE_URL}/carts/add");

    final response = await ApiRequest.post(
      url: url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!
      },
      body: postBody,
      middleware: BannedUser(),
    );
    _cartLog("/carts/add", url, postBody, response);
    return cartAddResponseFromJson(response.body);
  }

  Future<dynamic> getCartSummaryResponse() async {
    await AuthHelper().ensureUserReady();
    String postBody;

    if (guest_checkout_status.$ && !is_logged_in.$) {
      postBody = jsonEncode({"temp_user_id": temp_user_id.$});
    } else {
      postBody = jsonEncode({"user_id": user_id.$});
    }

    String url = ("${AppConfig.BASE_URL}/cart-summary");
    final response = await ApiRequest.post(
        url: url,
        body: postBody,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!,
        },
        middleware: BannedUser());

    _cartLog("/cart-summary", url, postBody, response);
    return cartSummaryResponseFromJson(response.body);
  }
}
