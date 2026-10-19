import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_list_box.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_image_slider.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_meta_data.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:readmore/readmore.dart';
import 'package:video_player/video_player.dart';

class CattleDetailScreen extends StatefulWidget {
  const CattleDetailScreen({super.key, this.animal});

  final AnimalModel? animal;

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
      final animal = await AnimalRepository.instance.getAnimal(animalId);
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
                  if (animal.saleType == 'auction') ...[
                    const SizedBox(height: TSizes.spaceBtwItems),
                    const TSectionHeading(
                      title: 'Auction bids',
                      showActionButton: false,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems / 2),
                    BidListBox(animalId: animal.id),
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
