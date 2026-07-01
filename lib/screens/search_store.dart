import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shop_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/shop_square_card.dart';
import 'package:flutter/material.dart';

class SearchStore extends StatefulWidget {
  const SearchStore({super.key});

  @override
  _SearchStoreState createState() => _SearchStoreState();
}

class _SearchStoreState extends State<SearchStore> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final List<dynamic> _shopList = [];
  bool _isInitial = true;
  int _page = 1;
  int _totalData = 0;
  bool _showLoadingContainer = false;
  String _searchKey = "";

  @override
  void initState() {
    super.initState();
    fetchData();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels ==
          _scrollController.position.maxScrollExtent) {
        if (_shopList.length < _totalData) {
          setState(() {
            _page++;
            _showLoadingContainer = true;
          });
          fetchData();
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchData() async {
    var response = await ShopRepository().getShops(
      page: _page,
      name: _searchKey,
    );
    _shopList.addAll(response.shops);
    _isInitial = false;
    _totalData = response.meta.total;
    _showLoadingContainer = false;
    setState(() {});
  }

  void _reset() {
    _shopList.clear();
    _isInitial = true;
    _page = 1;
    _totalData = 0;
    _showLoadingContainer = false;
    setState(() {});
  }

  Future<void> _onRefresh() async {
    _reset();
    await fetchData();
  }

  void _onSearch(String value) {
    _searchKey = value.trim();
    _reset();
    fetchData();
  }

  void _clearSearch() {
    _searchController.clear();
    _searchKey = "";
    _reset();
    fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection:
          app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: _buildAppBar(context),
        body: Stack(
          children: [
            Column(
              children: [
                _buildSearchField(context),
                Expanded(child: _buildBody()),
              ],
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _buildLoadingContainer(),
            ),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      scrolledUnderElevation: 0.0,
      elevation: 0.0,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Text(
        AppLocalizations.of(context)!.browse_all_sellers_ucf,
        style: TextStyle(
          fontSize: 16,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Container(
      color: MyTheme.mainColor,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: TextField(
        controller: _searchController,
        onSubmitted: _onSearch,
        onChanged: (value) {
          setState(() {}); // rebuild to show/hide clear button
          if (value.isEmpty) _clearSearch();
        },
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          prefixIcon: GestureDetector(
            onTap: () => _onSearch(_searchController.text),
            child: Icon(Icons.search, color: MyTheme.medium_grey),
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, color: MyTheme.medium_grey, size: 20),
                  onPressed: _clearSearch,
                )
              : null,
          hintText: AppLocalizations.of(context)!.search_here_ucf,
          hintStyle: TextStyle(fontSize: 13, color: MyTheme.textfield_grey),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: MyTheme.noColor, width: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: MyTheme.noColor, width: 1.0),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isInitial) {
      return ShimmerHelper()
          .buildSquareGridShimmer(scontroller: _scrollController);
    }

    if (_shopList.isEmpty) {
      return Center(
        child: Text(
          AppLocalizations.of(context)!.no_shop_is_available,
          style: TextStyle(color: MyTheme.font_grey),
        ),
      );
    }

    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: MyTheme.accent_color,
      onRefresh: _onRefresh,
      child: GridView.builder(
        controller: _scrollController,
        itemCount: _shopList.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.68,
        ),
        padding:
            const EdgeInsets.only(top: 10, bottom: 60, left: 18, right: 18),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemBuilder: (context, index) {
          return ShopSquareCard(
            id: _shopList[index].id,
            shopSlug: _shopList[index].slug ?? "",
            image: _shopList[index].logo,
            name: _shopList[index].name,
            stars:
                double.tryParse(_shopList[index].rating.toString()) ?? 0.0,
          );
        },
      ),
    );
  }

  Widget _buildLoadingContainer() {
    return Container(
      height: _showLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(
          _totalData == _shopList.length
              ? AppLocalizations.of(context)!.no_more_shops_ucf
              : AppLocalizations.of(context)!.loading_more_shops_ucf,
        ),
      ),
    );
  }
}
