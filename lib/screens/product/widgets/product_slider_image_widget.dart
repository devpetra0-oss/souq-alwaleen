import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

import '../../../helpers/shimmer_helper.dart';
import '../../../my_theme.dart';

// ignore: must_be_immutable
class ProductSliderImageWidget extends StatefulWidget {
  final List? productImageList;
  final PageController? carouselController;
  int? currentImage;
  ProductSliderImageWidget({
    super.key,
    this.productImageList,
    this.carouselController,
    this.currentImage,
  });

  @override
  State<ProductSliderImageWidget> createState() =>
      _ProductSliderImageWidgetState();
}

class _ProductSliderImageWidgetState extends State<ProductSliderImageWidget> {
  @override
  Widget build(BuildContext context) {
    if (widget.productImageList!.isEmpty) {
      return ShimmerHelper().buildBasicShimmer(height: 190.0);
    } else {
      final items = widget.productImageList!;
      return PageView.builder(
        controller: widget.carouselController,
        itemCount: items.length,
        onPageChanged: (index) {
          setState(() {
            widget.currentImage = index;
          });
        },
        itemBuilder: (context, index) {
          return Stack(
            children: <Widget>[
              InkWell(
                onTap: () => openPhotoDialog(context, items[widget.currentImage!]),
                child: SizedBox(
                  height: double.infinity,
                  width: double.infinity,
                  child: FadeInImage.assetNetwork(
                    placeholder: 'assets/placeholder_rectangle.png',
                    image: items[index],
                    fit: BoxFit.fitHeight,
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0.0, 0.9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(items.length, (dotIndex) {
                    return Container(
                      width: 8.0,
                      height: 8.0,
                      margin: const EdgeInsets.symmetric(
                        vertical: 10.0,
                        horizontal: 4.0,
                      ),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.currentImage == dotIndex
                            ? Colors.black.withOpacity(0.5)
                            : const Color(0xff484848).withOpacity(0.5),
                      ),
                    );
                  }),
                ),
              ),
            ],
          );
        },
      );
    }
  }

  openPhotoDialog(BuildContext context, path) => showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            child: Stack(
              children: [
                PhotoView(
                  enableRotation: true,
                  heroAttributes:
                      const PhotoViewHeroAttributes(tag: "someTag"),
                  imageProvider: NetworkImage(path),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    decoration: ShapeDecoration(
                      color: MyTheme.medium_grey_50,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(25)),
                      ),
                    ),
                    width: 40,
                    height: 40,
                    child: IconButton(
                      icon: Icon(Icons.clear, color: MyTheme.white),
                      onPressed: () {
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}
