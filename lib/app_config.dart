var this_year = DateTime.now().year.toString();

class AppConfig {
  //configure this
  static String copyright_text =
      "@ ActiveItZone $this_year"; //this shows in the splash screen
  static String app_name =
      "Active eCommerce CMS Demo"; //this shows in the splash screen
  static String search_bar_text =
      "Find your products"; //this will show in app Search bar.
  static String purchase_code =
      "9316e19b-8500-4079-b8ca-cf7d528efce1"; //enter your purchase code for the app from codecanyon
  static String system_key =
      "\$2y\$10\$ofB26tjNTu62yqoISfPZK.Bq6rq9ZSI79xRkO6gBPyE0U2ijtB8Sa"; //enter your purchase code for the app from codecanyon

  //Default language config
  static String default_language = "en";
  static String mobile_app_code = "en";
  static bool app_language_rtl = false;
  //configure this
  static const bool HTTPS = true; //if you are using localhost , set this to false
  static const DOMAIN_PATH = "souqalawaleen.com";//use only domain name without http:// or https://
  //do not configure these below
  static const String API_ENDPATH = "api/v2";
  static const String PROTOCOL = HTTPS ? "https://" : "http://";
  static const String RAW_BASE_URL = "$PROTOCOL$DOMAIN_PATH";
  static const String BASE_URL = "$RAW_BASE_URL/$API_ENDPATH";
}
