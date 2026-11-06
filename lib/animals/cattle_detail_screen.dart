import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_list_box.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_image_slider.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_meta_data.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/checkout_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/chat_detail_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';
import 'package:readmore/readmore.dart';
import 'package:video_player/video_player.dart';

typedef AnimalLoader = Future<AnimalModel> Function(String animalId);

class CattleDetailScreen extends StatefulWidget {
  const CattleDetailScreen({super.key, this.animal, this.loadAnimal});

  final AnimalModel? animal;
  final AnimalLoader? loadAnimal;

  @override
  State<CattleDetailScreen> createState() => _CattleDetailScreenState();
}

class _CattleDetailScreenState extends State<CattleDetailScreen> {
  AnimalModel? _animal;
  String? _errorMessage;
  String _selectedImage = '';
  bool _isLoading = true;
  bool _videoFailed = false;
  VideoPlayerController? _videoController;
  final NumberFormat _priceFormat = NumberFormat('#,##0.##', 'en_US');

  @override
  void initState() {
    super.initState();
    _loadAnimal();
  }

  Future<void> _loadAnimal() async {
    final animalId = widget.animal?.id;
    if (animalId == null || animalId.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'This listing does not have an API identifier.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final animal = await (widget.loadAnimal ??
          AnimalRepository.instance.getAnimal)(animalId);
      if (!mounted) return;
      setState(() {
        _animal = animal;
        _selectedImage = animal.mainImage;
        _isLoading = false;
      });
      if (animal.videoUrl.isNotEmpty) {
        await _initializeVideo(animal.videoUrl);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeVideo(String url) async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _videoController = controller;
    try {
      await controller.initialize();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _videoFailed = true);
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _chatWithSeller() async {
    if (_animal == null) return;
    try {
      final conversation = await ChatRepository.instance.startConversation(
        animalId: _animal!.id,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(conversation: conversation),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _settleAuction() async {
    if (_animal == null) return;
    try {
      await OrderRepository.instance.settleAuction(_animal!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Auction settled into an order!')),
      );
      _loadAnimal();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _aiPricePredictionSection(AnimalModel animal) {
    final predictedPrice = animal.aiPredictedPrice;
    if (predictedPrice == null ||
        !predictedPrice.isFinite ||
        predictedPrice <= 0) {
      return const SizedBox.shrink();
    }
    final askingPrice = double.tryParse(animal.salePrice);
    final priceDifference =
        askingPrice != null && askingPrice > 0
            ? askingPrice - predictedPrice
            : null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: TSizes.spaceBtwItems),
      padding: const EdgeInsets.all(TSizes.md),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        border: Border.all(color: TColors.primaryColor),
        borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Price Prediction',
            style: TextStyle(
              color: Color(0xFF14532D),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: TSizes.xs),
          Text('Predicted price: Rs. ${_priceFormat.format(predictedPrice)}'),
          Text(
            '${animal.saleType == 'auction' ? 'Seller starting price' : 'Seller asking price'}: '
            '${askingPrice == null ? 'Not available' : 'Rs. ${_priceFormat.format(askingPrice)}'}',
          ),
          if (priceDifference != null)
            Text(
              'Asking price difference: ${priceDifference >= 0 ? '+' : '-'}'
              'Rs. ${_priceFormat.format(priceDifference.abs())}',
            ),
          const SizedBox(height: TSizes.xs),
          const Text(
            'Estimated price generated using animal characteristics.',
            style: TextStyle(color: Colors.black54),
          ),
          if (animal.aiModelVersion.isNotEmpty)
            Text(
              'Model: ${animal.aiModelVersion}'
              '${animal.aiPredictionDate == null ? '' : ' · ${DateFormat.yMMMd().format(animal.aiPredictionDate!.toLocal())}'}',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_errorMessage != null || _animal == null) {
      return Scaffold(
        appBar: const TAppBar(showBackArrow: true),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(TSizes.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorMessage ?? 'Animal listing could not be loaded.'),
                const SizedBox(height: TSizes.spaceBtwItems),
                if (widget.animal?.id.isNotEmpty == true)
                  TextButton(
                    onPressed: _loadAnimal,
                    child: const Text('Try again'),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final animal = _animal!;
    final isDark = THelperFunctions.isDarkMode(context);
    final isAuction = animal.saleType == 'auction';
    final isSold = animal.status == 'sold';
    final isApproved = animal.status == 'approved';
    final isAuctionEnded =
        isAuction &&
        (animal.status == 'closed' ||
            (animal.auctionEndDateTime?.isAfter(DateTime.now()) == false));

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            TProductImageSlider(
              animal: animal,
              selectedImage: _selectedImage,
              onImageSelected:
                  (image) => setState(() => _selectedImage = image),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: TSizes.defaultSpace,
                bottom: TSizes.defaultSpace,
                right: TSizes.defaultSpace,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TProductMetaData(animal: animal),
                  _aiPricePredictionSection(animal),
                  if (isSold) ...[
                    const SizedBox(height: TSizes.spaceBtwItems),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(TSizes.md),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        border: Border.all(color: Colors.red.shade300),
                        borderRadius: BorderRadius.circular(
                          TSizes.cardRadiusMd,
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.red),
                          SizedBox(width: 8),
                          Text(
                            'This animal listing has been SOLD.',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isAuctionEnded && !isSold && !isApproved) ...[
                    const SizedBox(height: TSizes.spaceBtwItems),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(TSizes.md),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(
                          TSizes.cardRadiusMd,
                        ),
                      ),
                      child: const Text(
                        'Auction Ended',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                  if (isAuction && isApproved && !isSold) ...[
                    const SizedBox(height: TSizes.spaceBtwItems),
                    const TSectionHeading(
                      title: 'Auction bids',
                      showActionButton: false,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems / 2),
                    BidListBox(
                      animalId: animal.id,
                      auctionEndAt: animal.auctionEndDateTime,
                    ),
                  ],
                  if (animal.videoUrl.isNotEmpty) ...[
                    const SizedBox(height: TSizes.spaceBtwItems),
                    const TSectionHeading(
                      title: 'Video',
                      showActionButton: false,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems / 2),
                    if (_videoFailed)
                      const Text('The listing video could not be loaded.')
                    else if (_videoController?.value.isInitialized == true)
                      AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            VideoPlayer(_videoController!),
                            IconButton(
                              icon: Icon(
                                _videoController!.value.isPlaying
                                    ? Icons.pause_circle
                                    : Icons.play_circle,
                                size: 50,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                setState(() {
                                  _videoController!.value.isPlaying
                                      ? _videoController!.pause()
                                      : _videoController!.play();
                                });
                              },
                            ),
                          ],
                        ),
                      )
                    else
                      const Center(child: CircularProgressIndicator()),
                  ],
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const TSectionHeading(
                    title: 'Description',
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  ReadMoreText(
                    animal.description.isEmpty
                        ? 'No description was provided.'
                        : animal.description,
                    trimLines: 2,
                    trimMode: TrimMode.Line,
                    trimCollapsedText: 'See More',
                    trimExpandedText: 'Less',
                    moreStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: TColors.primaryColor,
                    ),
                    lessStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: TColors.grey,
                    ),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems * 4),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TSizes.defaultSpace,
          vertical: TSizes.md,
        ),
        decoration: BoxDecoration(
          color: isDark ? TColors.darkerGrey : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              // Chat With Seller Button
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.chat_outlined),
                  label: const Text('Contact Seller'),
                  onPressed: _chatWithSeller,
                ),
              ),
              const SizedBox(width: TSizes.spaceBtwItems),

              // Action Button (Buy Now or Settle Auction)
              if (!isAuction && isApproved && !isSold)
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('Buy Now'),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CheckoutScreen(animal: animal),
                        ),
                      );
                    },
                  ),
                )
              else if (isAuction && isApproved && !isSold)
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber.shade900,
                    ),
                    icon: const Icon(Icons.gavel),
                    label: const Text('Settle Auction'),
                    onPressed: _settleAuction,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
