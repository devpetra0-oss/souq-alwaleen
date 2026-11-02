import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
import 'package:active_ecommerce_cms_demo_app/custom/text_styles.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/mini_product_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../custom/cart_seller_item_list_widget.dart';
import '../../presenter/cart_provider.dart';

class Cart extends StatefulWidget {
  const Cart({
    super.key,
    this.has_bottomnav,
    this.from_navigation = false,
    this.counter,
  });

  final bool? has_bottomnav;
  final bool from_navigation;
  final CartCounter? counter;

  @override
  _CartState createState() => _CartState();
}

class _CartState extends State<Cart> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  List<dynamic> _recommendedProducts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      cartProvider.reset(); // Clear previous cart state
      cartProvider.initState(context); // Fetch fresh data
    });
    _fetchRecommendations();
  }

  Future<void> _fetchRecommendations() async {
    debugPrint('CART_REC_DEBUG is_logged_in=${is_logged_in.$}');
    if (is_logged_in.$ == true) {
      try {
        final response = await ProductRepository().lastViewProduct();
        debugPrint(
          'CART_REC_DEBUG lastViewProduct products=${response.products?.length}',
        );
        if (response.products != null && response.products!.isNotEmpty) {
          if (mounted) {
            setState(() {
              _recommendedProducts = response.products!.take(5).toList();
            });
          }
          return;
        }
      } catch (e, st) {
        debugPrint('CART_REC_DEBUG lastViewProduct EXCEPTION: $e\n$st');
      }
    }

    try {
      final response = await ProductRepository().getBestSellingProducts();
      debugPrint(
        'CART_REC_DEBUG getBestSellingProducts products=${response.products?.length}',
      );
      if (response.products != null && response.products!.isNotEmpty && mounted) {
        setState(() {
          _recommendedProducts = response.products!.take(5).toList();
        });
      }
    } catch (e, st) {
      debugPrint('CART_REC_DEBUG getBestSellingProducts EXCEPTION: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, _) {
        return Directionality(
          textDirection:
          app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: const Color(0xffF7F7F9),
            appBar: buildAppBar(context),
            body: Stack(
              children: [
                RefreshIndicator(
                  color: MyTheme.accent_color,
                  backgroundColor: Colors.white,
                  onRefresh: () => cartProvider.onRefresh(context),
                  displacement: 0,
                  child: CustomScrollView(
                    controller: cartProvider.mainScrollController,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverList(
                        delegate: SliverChildListDelegate([
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                            child: buildCartSellerList(cartProvider, context),
                          ),
                          buildRecommendationsSection(),
                          Container(
                            height: widget.has_bottomnav!
                                ? MediaQuery.of(context).size.height * 0.2
                                : 100,
                          ),
                        ]),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: buildBottomContainer(cartProvider),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Container buildBottomContainer(CartProvider cartProvider) {
    final bool canProceed =
        cartProvider.shopList.isNotEmpty && !cartProvider.isAnyItemOutOfStock;

    return Container(
      decoration: const BoxDecoration(color: Color(0xffF7F7F9)),
      height: widget.has_bottomnav! ? 200 : 120,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 4),
        child: Column(
          children: [
            Container(
              height: 46,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14.0),
                color: MyTheme.soft_accent_color,
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18.0),
                    child: Text(
                      AppLocalizations.of(context)!.total_amount_ucf,
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18.0),
                    child: Text(
                      cartProvider.cartTotalString,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Container(
                    height: 54,
                    width: (MediaQuery.of(context).size.width - 48),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.0),
                      boxShadow: canProceed
                          ? [
                              BoxShadow(
                                color: MyTheme.accent_color.withOpacity(0.24),
                                blurRadius: 14,
                                spreadRadius: 0.0,
                                offset: const Offset(0.0, 6.0),
                              ),
                            ]
                          : null,
                    ),
                    child: Btn.basic(
                      minWidth: MediaQuery.of(context).size.width,
                      color: canProceed ? Color(0xFFD1A76D) : Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                      child: Text(
                        AppLocalizations.of(context)!.proceed_to_shipping_ucf,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      onPressed: canProceed
                          ? () => cartProvider.onPressProceedToShipping(context)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xffF7F7F9),
      leading: Builder(
        builder: (context) => widget.from_navigation
            ? UsefulElements.backToMain(context, go_back: false)
            : UsefulElements.backButton(context),
      ),
      title: Text(
        AppLocalizations.of(context)!.shopping_cart_ucf,
        style: TextStyles.buildAppBarTexStyle(),
      ),
      elevation: 0.0,
    );
  }

  Widget buildCartSellerList(CartProvider cartProvider, BuildContext context) {
    if (cartProvider.isInitial && cartProvider.shopList.isEmpty) {
      return ShimmerHelper().buildListShimmer(
        item_count: 5,
        item_height: 100.0,
      );
    } else if (cartProvider.shopList.isNotEmpty) {
      return ListView.separated(
        separatorBuilder: (context, index) => const SizedBox(height: 26),
        itemCount: cartProvider.shopList.length,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 16,
                      color: MyTheme.dark_font_grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cartProvider.shopList[index].name,
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        letterSpacing: 0.1,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      (cartProvider.shopList[index].subTotal ?? '').replaceAll(
                        SystemConfig.systemCurrency?.code ?? '',
                        SystemConfig.systemCurrency?.symbol ?? '',
                      ),
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              CartSellerItemListWidget(
                sellerIndex: index,
                cartProvider: cartProvider,
                context: context,
              ),
            ],
          );
        },
      );
    } else if (!cartProvider.isInitial && cartProvider.shopList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              AppLocalizations.of(context)!.cart_is_empty,
              style: const TextStyle(color: MyTheme.font_grey),
            ),
          ],
        ),
      );
    } else {
      return const Center(child: CircularProgressIndicator());
    }
  }

  Widget buildRecommendationsSection() {
    debugPrint(
      'CART_REC_DEBUG buildRecommendationsSection count=${_recommendedProducts.length}',
    );
    if (_recommendedProducts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Text(
            AppLocalizations.of(context)!.products_you_may_also_like,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 205,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemExtent: 160,
            itemCount: _recommendedProducts.length,
            itemBuilder: (context, index) {
              final product = _recommendedProducts[index];
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: MiniProductCard(
                  id: product.id,
                  slug: product.slug,
                  image: product.thumbnail_image,
                  name: product.name,
                  main_price: product.main_price,
                  stroked_price: product.stroked_price,
                  has_discount: product.has_discount,
                  discount: product.discount,
                  is_wholesale: product.isWholesale,
                  rating: product.rating,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}