import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/models/chat_models.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/widget/chat_bubble.dart';
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';
import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io_client;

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
  bool _realtimeConnected = false;
  Timer? _pollingTimer;
  socket_io_client.Socket? _socket;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _connectRealtime();
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted &&
          !_realtimeConnected &&
          ConnectionMonitor.instance.isBackendAvailable) {
        _loadMessages(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _socket?.emit('leave_conversation', widget.conversation.id);
    _socket?.disconnect();
    _socket?.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _connectRealtime() async {
    try {
      final token = await TokenStorage.read();
      if (!mounted || token == null || token.isEmpty) return;

      final socket = socket_io_client.io(
        APIConstants.baseUrl,
        <String, dynamic>{
          'transports': ['websocket'],
          'autoConnect': false,
          'auth': {'token': token},
        },
      );
      _socket = socket;
      socket.onConnect((_) {
        _realtimeConnected = true;
        socket.emit('join_conversation', widget.conversation.id);
      });
      socket.onDisconnect((_) => _realtimeConnected = false);
      socket.onConnectError((error) {
        _realtimeConnected = false;
        debugPrint('Realtime chat connection failed: $error');
      });
      socket.on('new_message', _handleRealtimeMessage);
      socket.connect();
    } catch (error) {
      debugPrint('Realtime chat setup failed: $error');
    }
  }

  void _handleRealtimeMessage(dynamic data) {
    if (data is! Map) {
      debugPrint('Ignoring malformed realtime chat message.');
      return;
    }
    final message = ChatMessageModel.fromJson(Map<String, dynamic>.from(data));
    if (message.id.isEmpty ||
        message.conversationId != widget.conversation.id) {
      debugPrint('Ignoring realtime message for another conversation.');
      return;
    }
    _appendMessage(message);
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final list = await ChatRepository.instance.getMessages(
        widget.conversation.id,
      );
      if (!mounted) return;
      final messagesById = <String, ChatMessageModel>{
        for (final message in _messages) _messageKey(message): message,
      };
      for (final message in list) {
        final key = _messageKey(message);
        final previous = messagesById[key];
        if (previous == null ||
            message.deliveryStatus == ChatDeliveryStatus.sent) {
          messagesById[key] = message;
        }
      }
      final mergedMessages =
          messagesById.values.toList()..sort((left, right) {
            final leftAt =
                left.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final rightAt =
                right.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return leftAt.compareTo(rightAt);
          });
      final shouldScroll =
          !silent || (mergedMessages.length > _messages.length);
      setState(() {
        _messages = mergedMessages;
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

  void _appendMessage(ChatMessageModel message) {
    if (!mounted) return;
    final existingIndex = _messages.indexWhere(
      (existing) => _messageKey(existing) == _messageKey(message),
    );
    setState(() {
      if (existingIndex < 0) {
        _messages.add(message);
      } else {
        _messages[existingIndex] = message;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  String _messageKey(ChatMessageModel message) =>
      message.clientMessageId.isNotEmpty ? message.clientMessageId : message.id;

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
      _appendMessage(newMsg);
      if (newMsg.deliveryStatus == ChatDeliveryStatus.pending) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message saved and pending sync.')),
        );
      }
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
                          deliveryStatus: switch (msg.deliveryStatus) {
                            ChatDeliveryStatus.sent => '',
                            ChatDeliveryStatus.pending => 'Pending sync',
                            ChatDeliveryStatus.failed => 'Sync failed',
                          },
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
