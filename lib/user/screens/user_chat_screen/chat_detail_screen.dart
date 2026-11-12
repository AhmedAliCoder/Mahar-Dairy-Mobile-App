import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_network_image.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/models/chat_models.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/widget/chat_bubble.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class ChatDetailScreen extends StatefulWidget {
  const ChatDetailScreen({super.key, required this.conversation});

  final ConversationModel conversation;

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessageModel> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) _loadMessages(silent: true);
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final list = await ChatRepository.instance.getMessages(
        widget.conversation.id,
      );
      if (!mounted) return;
      final shouldScroll = !silent || (list.length > _messages.length);
      setState(() {
        _messages = list;
        _isLoading = false;
      });
      if (shouldScroll) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {
      if (!mounted) return;
      if (!silent) setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    _messageController.clear();
    setState(() => _isSending = true);

    try {
      final newMsg = await ChatRepository.instance.sendMessage(
        widget.conversation.id,
        text,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(newMsg);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = THelperFunctions.isDarkMode(context);

    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: widget.conversation.otherName,
        actions: [
          if (widget.conversation.breed.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: TSizes.md),
              child: Chip(
                backgroundColor: Colors.white.withOpacity(0.2),
                label: Text(
                  '${widget.conversation.animalType} - ${widget.conversation.breed}',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: TColors.lightGreen,
              child:
                  widget.conversation.otherPicture.isEmpty
                      ? const Icon(Icons.person, color: TColors.darkGreen)
                      : ClipOval(
                        child: AnimalNetworkImage(
                          url: widget.conversation.otherPicture,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
            ),
            title: Text(
              widget.conversation.otherName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Seller'),
          ),
          // Animal Listing Context Bar (if attached)
          if (widget.conversation.animalId.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: TSizes.defaultSpace,
                vertical: TSizes.sm,
              ),
              color: isDark ? TColors.darkerGrey : Colors.grey.shade100,
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child:
                        widget.conversation.animalImage.isNotEmpty
                            ? Image.network(
                              widget.conversation.animalImage,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) =>
                                      const Icon(Icons.pets, size: 28),
                            )
                            : const Icon(Icons.pets, size: 28),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Regarding: ${widget.conversation.animalType} (${widget.conversation.breed})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Messages View
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _messages.isEmpty
                    ? Center(
                      child: Text(
                        'No messages yet. Say hello!',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    )
                    : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(TSizes.defaultSpace),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        final isMe =
                            msg.senderId != widget.conversation.otherUserId;
                        final timeStr =
                            msg.createdAt != null
                                ? DateFormat('hh:mm a').format(msg.createdAt!)
                                : '';

                        return ChatBubble(
                          message: msg.body,
                          isMe: isMe,
                          time: timeStr,
                          senderLabel:
                              msg.senderName.isEmpty
                                  ? ''
                                  : '${msg.senderName} · ${msg.senderRole}',
                        );
                      },
                    ),
          ),

          // Message Input Field
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: TSizes.defaultSpace,
              vertical: TSizes.sm,
            ),
            decoration: BoxDecoration(
              color: isDark ? TColors.darkerGrey : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor:
                            isDark
                                ? Colors.grey.shade900
                                : Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: TColors.primaryColor,
                    child: IconButton(
                      icon:
                          _isSending
                              ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : const Icon(
                                Icons.send,
                                color: Colors.white,
                                size: 18,
                              ),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
