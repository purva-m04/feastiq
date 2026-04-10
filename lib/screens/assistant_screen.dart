import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/events_provider.dart';
import '../models/event_model.dart';
import '../services/gemini_service.dart';
import '../widgets/app_theme.dart';
import '../widgets/common_widgets.dart';


class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  EventModel? _selectedEvent;
  bool _isTyping = false;

  final List<Map<String, String>> _messages = [
    {
      'role': 'bot',
      'text':
          'Hi! I\'m your FeastIQ assistant 🎉\n\nAsk me anything about budgets, vendors, food menus, checklists, or event planning tips. You can also pick an event above so I can give you specific advice!',
    },
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isTyping) return;

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isTyping = true;
      _controller.clear();
    });
    _scrollToBottom();

    // Build context string from selected event
    String? eventContext;
    if (_selectedEvent != null) {
      eventContext =
          'Event "${_selectedEvent!.title}" (${_selectedEvent!.type}), '
          'Date: ${_selectedEvent!.date}, '
          'Venue: ${_selectedEvent!.venue} in ${_selectedEvent!.city}, '
          'Guests: ${_selectedEvent!.guestCount}, '
          'Budget: ₹${_selectedEvent!.budget.toStringAsFixed(0)}';
    }

    // Pass full history (excluding the typing indicator)
    final historyForApi = List<Map<String, String>>.from(_messages);

    final reply = await GeminiService.chat(
      userMessage: text,
      history: historyForApi,
      eventContext: eventContext,
    );

    if (!mounted) return;
    setState(() {
      _messages.add({'role': 'bot', 'text': reply});
      _isTyping = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        actions: [
          // Show AI status badge
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: GeminiService.isConfigured
                      ? AppColors.mint
                      : AppColors.butter,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  GeminiService.isConfigured ? '✦ Gemini' : 'Basic',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: GeminiService.isConfigured
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Event context picker ────────────────────────────────────
          Consumer<EventsProvider>(
            builder: (context, provider, _) {
              if (provider.events.isEmpty) return const SizedBox.shrink();
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                color: AppColors.background,
                child: Row(
                  children: [
                    const Icon(Icons.event_note_rounded,
                        size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<EventModel?>(
                          value: _selectedEvent,
                          hint: const Text('Chat about a specific event…',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary)),
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem<EventModel?>(
                              value: null,
                              child: Text('General planning',
                                  style: TextStyle(fontSize: 13)),
                            ),
                            ...provider.events.map(
                              (e) => DropdownMenuItem<EventModel?>(
                                value: e,
                                child: Text(e.title,
                                    style: const TextStyle(fontSize: 13),
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedEvent = v),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),

          // ── Messages list ────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(18),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                // Typing indicator
                if (_isTyping && index == _messages.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: _TypingIndicator(),
                  );
                }

                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return _ChatBubble(
                    text: msg['text'] ?? '', isUser: isUser);
              },
            ),
          ),

          // ── Input bar ────────────────────────────────────────────────
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(
                    top: BorderSide(color: AppColors.border, width: 1)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Ask about budget, food, vendors…',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: _isTyping
                          ? AppColors.border
                          : AppColors.primaryDark,
                      padding: const EdgeInsets.all(14),
                    ),
                    onPressed: _isTyping ? null : _sendMessage,
                    icon:
                        const Icon(Icons.send_rounded, color: Colors.white),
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

// ── Chat bubble ───────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  const _ChatBubble({required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppColors.peach : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 20),
          ),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          text,
          style: const TextStyle(
              color: AppColors.textPrimary, height: 1.5, fontSize: 14.5),
        ),
      ),
    );
  }
}

// ── Typing indicator ──────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
          ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(4),
        ),
        border: Border.all(color: AppColors.border),
      ),
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            3,
            (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryDark.withValues(
                  alpha: 0.3 + 0.7 * (((_anim.value + i * 0.3) % 1.0)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
