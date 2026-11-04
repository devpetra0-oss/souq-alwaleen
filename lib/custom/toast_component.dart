import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../l10n/app_localizations.dart';
import '../my_theme.dart';

class ToastComponent {
  static showDialog(String msg, {duration = 0, gravity = 0}) {
    // Keep the toast short: collapse line breaks/extra spaces and cut very
    // long text so it never grows into a tall box.
    var text = msg.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length > 100) text = '${text.substring(0, 100).trimRight()}…';
    Fluttertoast.showToast(
      msg: text,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Color.fromRGBO(239, 239, 239, .9),
      textColor: MyTheme.font_grey,
      fontSize: 14.0,

    );
  }
}
