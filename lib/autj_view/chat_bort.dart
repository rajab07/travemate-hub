import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:turist_app/components/popin_text.dart';
import 'package:turist_app/utils/app_colors.dart';

class ChatBort extends StatefulWidget {
  const ChatBort({super.key});

  @override
  State<ChatBort> createState() => _ChatBortState();
}

class _ChatBortState extends State<ChatBort> {
  final TextEditingController chatcontroller = TextEditingController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      text:
          'Ask me anything about travel, destinations, routes, hotels, transport, packing, visas, or local tips.',
      isUser: false,
    ),
  ];
  bool _isSending = false;

  @override
  void dispose() {
    chatcontroller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_isSending) return;

    final userMessage = chatcontroller.text.trim();
    if (userMessage.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(text: userMessage, isUser: true));
      _isSending = true;
      chatcontroller.clear();
    });

    try {
      final reply = await _fetchTravelReply(userMessage);
      if (!mounted) return;

      setState(() {
        _messages.add(_ChatMessage(text: reply, isUser: false));
      });
    } catch (error) {
      if (!mounted) return;

      final errMsg = error.toString();
      setState(() {
        _messages.add(
          _ChatMessage(
            text:
                'Error contacting chat backend: ${errMsg.length > 200 ? '${errMsg.substring(0, 200)}...' : errMsg}',
            isUser: false,
          ),
        );
      });

      debugPrint('Chat request failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<String> _fetchTravelReply(String userMessage) async {
    final response = await http.post(
      Uri.parse('${_chatApiBaseUrl()}/api/chat'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'query': userMessage}),
    );

    debugPrint('Chat API status=${response.statusCode} body=${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Chat API request failed: ${response.statusCode}');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Invalid JSON from chat API: $e');
    }

    final success = decoded['success'] as bool?;
    final answer = decoded['answer'] as String?;
    final confidence = decoded['confidence'];
    final error = decoded['error'] as String?;

    debugPrint('Chat API parsed success=$success confidence=$confidence');

    if (answer == null || answer.trim().isEmpty) {
      throw Exception('Empty response returned from chat API.');
    }

    // If backend flagged success=false but returned an answer, show it with a note
    if (success == false) {
      final note = error != null
          ? ' (backend error: $error)'
          : ' (low confidence)';
      return '${answer.trim()}$note';
    }

    return answer.trim();
  }

  String _chatApiBaseUrl() {
    if (kIsWeb) {
      return 'http://localhost:5000';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://localhost:5000';
      default:
        return 'http://localhost:5000';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenheight = MediaQuery.of(context).size.height;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back),
        ),
        titleSpacing: screenWidth * 0.2,
        title: popintext(
          text: 'Chat Bot',
          fontSize: 16,
          color: AppColors.black,
          fw: FontWeight.w600,
        ),
        actions: [Icon(Icons.more_vert_outlined)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  return _ChatBubble(message: message);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: chatcontroller,
                      textInputAction: TextInputAction.send,
                      onFieldSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Ask a travel question',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppColors.grey),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: screenheight * 0.09,
                    width: screenWidth * 0.17,
                    decoration: BoxDecoration(
                      color: AppColors.blueascent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      onPressed: _isSending ? null : _sendMessage,
                      icon: _isSending
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Icon(Icons.arrow_upward, color: AppColors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});

  final String text;
  final bool isUser;
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final alignment = message.isUser
        ? Alignment.centerRight
        : Alignment.centerLeft;
    final color = message.isUser
        ? AppColors.blueascent
        : AppColors.grey.withOpacity(0.15);
    final textColor = message.isUser ? AppColors.white : AppColors.black;

    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message.text,
          style: TextStyle(color: textColor, height: 1.35),
        ),
      ),
    );
  }
}
