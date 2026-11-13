import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_list_box.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_image_slider.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_meta_data.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/checkout_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/chat_detail_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';
import 'package:provider/provider.dart';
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
  bool _isActionInProgress = false;
  int _bidRefresh = 0;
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

  Future<void> _sellToHighestBidder() async {
    if (_animal == null) return;
    setState(() => _isActionInProgress = true);
    try {
      final bidSummary = await AnimalRepository.instance.getBidSummary(
        _animal!.id,
      );
      final bids = List<Map<String, dynamic>>.from(
        bidSummary['bids'] ?? const [],
      );
      if (bids.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('There is no valid bid to sell to.')),
          );
        }
        return;
      }
      final highestBid = num.tryParse(
        bidSummary['currentHighestBid']?.toString() ??
            bids.first['amount']?.toString() ??
            '',
      );
      if (highestBid == null || highestBid <= 0) {
        throw Exception('The highest bid could not be verified.');
      }
      final bidderName = bids.first['bidderName']?.toString() ?? 'Bidder';
      final expectedBidId = bids.first['id']?.toString() ?? '';
      if (expectedBidId.isEmpty) {
        throw Exception('The highest bid could not be verified.');
      }
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Sell to Highest Bidder?'),
              content: Text(
                'Sell this animal to $bidderName for PKR ${_priceFormat.format(highestBid)}? '
                'This will close the auction and create the sale order.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Confirm Sale'),
                ),
              ],
            ),
      );
      if (confirmed != true || !mounted) return;
      await OrderRepository.instance.settleAuction(
        _animal!.id,
        expectedBidId: expectedBidId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal sold to the highest bidder.')),
      );
      await _loadAnimal();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActionInProgress = false);
    }
  }

  Future<void> _placeBid() async {
    final animal = _animal;
    if (animal == null) return;
    setState(() => _isActionInProgress = true);
    final controller = TextEditingController();
    try {
      final summary = await AnimalRepository.instance.getBidSummary(animal.id);
      if (summary['biddingAllowed'] != true) {
        throw Exception('Bidding is not available for this auction.');
      }
      final highestBid = num.tryParse(
        summary['currentHighestBid']?.toString() ?? '',
      );
      final minimumBid = num.tryParse(
        summary['minimumNextBid']?.toString() ?? '',
      );
      if (minimumBid == null) {
        throw Exception('The minimum next bid could not be verified.');
      }
      controller.text = _priceFormat.format(minimumBid);
      if (!mounted) return;
      var auctionEnded = false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder:
            (context) => StatefulBuilder(
              builder:
                  (context, setDialogState) => AlertDialog(
                    title: const Text('Place Bid'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current highest bid: ${highestBid == null ? 'No bids yet' : 'PKR ${_priceFormat.format(highestBid)}'}',
                        ),
                        Text(
                          'Minimum next bid: PKR ${_priceFormat.format(minimumBid)}',
                        ),
                        Text(
                          'Suggested next bid: PKR ${_priceFormat.format(minimumBid)}',
                        ),
                        if (animal.auctionEndDateTime != null)
                          Row(
                            children: [
                              const Text('Remaining: '),
                              AuctionCountdown(
                                endAt: animal.auctionEndDateTime,
                                onEnded:
                                    () => setDialogState(
                                      () => auctionEnded = true,
                                    ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Your bid',
                            prefixText: 'PKR ',
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed:
                            auctionEnded
                                ? null
                                : () => Navigator.pop(context, true),
                        child: const Text('Place Bid'),
                      ),
                    ],
                  ),
            ),
      );
      if (confirmed != true || !mounted) return;
      final input = controller.text.trim().replaceAll(',', '');
      final amount = num.tryParse(input);
      if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(input) ||
          amount == null ||
          amount < minimumBid) {
        throw Exception(
          'Enter a bid of at least PKR ${_priceFormat.format(minimumBid)}.',
        );
      }
      await AnimalRepository.instance.placeBid(
        animalId: animal.id,
        amount: amount,
      );
      if (!mounted) return;
      setState(() => _bidRefresh++);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Your bid was placed.')));
      await _loadAnimal();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
      await _loadAnimal();
    } finally {
      controller.dispose();
      if (mounted) setState(() => _isActionInProgress = false);
    }
  }

  Future<void> _deleteListing() async {
    final animal = _animal;
    if (animal == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete listing?'),
            content: const Text(
              'Listings with bids are safely archived so their bidding history is preserved. Sold listings and listings with orders cannot be deleted.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete Listing'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isActionInProgress = true);
    try {
      await AnimalRepository.instance.deleteAnimal(animal.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing deleted or safely archived.')),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActionInProgress = false);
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

  Widget _aiHealthPredictionSection(AnimalModel animal) {
    if (animal.aiPredictedHealth.isEmpty) return const SizedBox.shrink();
    final confidence = animal.aiHealthConfidence;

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
            'AI Health Prediction',
            style: TextStyle(
              color: Color(0xFF14532D),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: TSizes.xs),
          Row(
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                color: Color(0xFF14532D),
              ),
              const SizedBox(width: TSizes.xs),
              Expanded(
                child: Text(
                  'Predicted health: ${animal.aiPredictedHealth}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (confidence != null)
            Text(
              'Model probability: ${(confidence * 100).toStringAsFixed(0)}%',
            ),
          if (animal.aiHealthModelVersion.isNotEmpty)
            Text(
              'Model: ${animal.aiHealthModelVersion}'
              '${animal.aiHealthPredictionDate == null ? '' : ' · ${DateFormat.yMMMd().add_jm().format(animal.aiHealthPredictionDate!.toLocal())}'}',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
          const SizedBox(height: TSizes.xs),
          const Text(
            'AI-generated estimate for information only; it does not replace a veterinary examination.',
            style: TextStyle(color: Colors.black54),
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
    final currentUser =
        context.watch<UserProvider?>()?.user ?? UserModel.empty();
    final isOwner =
        currentUser.id.isNotEmpty && animal.ownerId == currentUser.id;
    final isAdmin = currentUser.role == 'admin';
    final canDelete = (isOwner || isAdmin) && animal.status != 'sold';
    final isDark = THelperFunctions.isDarkMode(context);
    final isAuction = animal.saleType == 'auction';
    final isSold = animal.status == 'sold';
    final isApproved = animal.status == 'approved';
    final isAuctionEnded =
        isAuction &&
        (animal.status == 'closed' ||
            animal.auctionEndDateTime?.isAfter(DateTime.now()) == false);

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
                  _aiHealthPredictionSection(animal),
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
                  if (isAuctionEnded && !isSold) ...[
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
                      key: ValueKey('${animal.id}-$_bidRefresh'),
                      animalId: animal.id,
                      auctionEndAt: animal.auctionEndDateTime,
                      onAuctionEnd: () {
                        if (mounted) setState(() {});
                      },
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
              if (!isOwner)
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('Chat with Seller'),
                    onPressed: _isActionInProgress ? null : _chatWithSeller,
                  ),
                ),
              if (!isOwner &&
                  ((!isAuction && isApproved && !isSold) ||
                      (isAuction &&
                          isApproved &&
                          !isSold &&
                          !isAuctionEnded))) ...[
                const SizedBox(width: TSizes.spaceBtwItems),
                Expanded(
                  child:
                      !isAuction
                          ? ElevatedButton.icon(
                            icon: const Icon(Icons.shopping_bag_outlined),
                            label: const Text('Buy Now'),
                            onPressed:
                                _isActionInProgress
                                    ? null
                                    : () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (_) => CheckoutScreen(
                                                animal: animal,
                                              ),
                                        ),
                                      );
                                    },
                          )
                          : ElevatedButton.icon(
                            icon: const Icon(Icons.gavel),
                            label: const Text('Place Bid'),
                            onPressed: _isActionInProgress ? null : _placeBid,
                          ),
                ),
              ],
              if (isOwner && isAuction && isApproved && !isSold) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TColors.primaryColor,
                    ),
                    icon:
                        _isActionInProgress
                            ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.sell_outlined),
                    label: const Text('Sell to Highest Bidder'),
                    onPressed:
                        _isActionInProgress ? null : _sellToHighestBidder,
                  ),
                ),
              ],
              if (canDelete) ...[
                if (!isOwner || (isAuction && isApproved && !isSold))
                  const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Delete listing',
                  onPressed: _isActionInProgress ? null : _deleteListing,
                  icon: const Icon(Icons.delete_outline),
                  color: Colors.red.shade700,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
