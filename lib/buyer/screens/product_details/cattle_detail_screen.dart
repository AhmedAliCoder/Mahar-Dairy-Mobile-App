import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/widgets/bid_list_box.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/widgets/product_image_slider.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/widgets/product_meta_data.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/widgets/rating_and_share.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:readmore/readmore.dart';
import 'package:video_player/video_player.dart';

class CattleDetailScreen extends StatefulWidget {
  const CattleDetailScreen({super.key});

  @override
  State<CattleDetailScreen> createState() => _TProductDetailScreenState();
}

class _TProductDetailScreenState extends State<CattleDetailScreen> {
  final PageController _pageController = PageController();
  int currentPage = 0;
  bool isExpanded = false;
  late VideoPlayerController _videoController;
  @override
  void initState() {
    super.initState();
    _videoController = VideoPlayerController.networkUrl(
        Uri.parse(
          "https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4",
        ),
      )
      ..initialize().then((_) {
        setState(() {});
      });
  }

  @override
  void dispose() {
    _videoController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            //Product Image Slider
            const TProductImageSlider(),
            //Product Detail
            Padding(
              padding: const EdgeInsets.only(
                left: TSizes.defaultSpace,
                bottom: TSizes.defaultSpace,
                right: TSizes.defaultSpace,
              ),
              child: Column(
                children: [
                  //Rating & Share
                  const TRatingAndShare(),
                  //Price, Title, Seller and Qualties
                  const TProductMetaData(),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: TSectionHeading(
                      title: "AI Detail",
                      showActionButton: false,
                    ),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "AI Predicted Price:",
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                        const Text(
                          "Rs. 345,000",
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "AI Health:",
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                        const Text(
                          "Excellent",
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  TSectionHeading(title: "Bid List"),
                  BidListBox(),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// 🎥 VIDEO SECTIONconst
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TSectionHeading(
                      title: "Video",
                      showActionButton: false,
                    ),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  if (_videoController.value.isInitialized)
                    AspectRatio(
                      aspectRatio: _videoController.value.aspectRatio,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          VideoPlayer(_videoController),
                          IconButton(
                            icon: Icon(
                              _videoController.value.isPlaying
                                  ? Icons.pause_circle
                                  : Icons.play_circle,
                              size: 50,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              setState(() {
                                _videoController.value.isPlaying
                                    ? _videoController.pause()
                                    : _videoController.play();
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: TSizes.spaceBtwItems),
                  //Description
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: TSectionHeading(
                      title: "Description",
                      showActionButton: false,
                    ),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  const ReadMoreText(
                    "This Kamori goat is one of the most famous and attractive goat breeds in Pakistan, especially found in Sindh. It is highly valued for its beauty, milk production, and adaptability.",
                    trimLines: 2,
                    trimMode: TrimMode.Line,
                    trimCollapsedText: "See More",
                    trimExpandedText: "Less",
                    moreStyle: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: TColors.primaryColor,
                    ),
                    lessStyle: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: TColors.grey,
                    ),
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems * 2),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
