import '../../../ui/core/widgets/dialog_actions.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/widgets/kkanyang_lines.dart';
import '../../../ui/core/widgets/mascot.dart';

class AiCoachMessage {
  const AiCoachMessage({
    required this.messageId,
    required this.role,
    required this.content,
    required this.createdAt,
  });
  final int messageId;
  final String role;
  final String content;
  final String createdAt;

  factory AiCoachMessage.fromJson(Map<String, dynamic> j) => AiCoachMessage(
        messageId: j['message_id'] as int,
        role: j['role'] as String,
        content: j['content'] as String,
        createdAt: j['created_at'] as String,
      );
}

class AiCoachPage extends StatefulWidget {
  const AiCoachPage({super.key, required this.api});
  final ApiClient api;

  @override
  State<AiCoachPage> createState() => _AiCoachPageState();
}

class _AiCoachPageState extends State<AiCoachPage> {
  final List<AiCoachMessage> _messages = [];
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _loading = false;
  bool _sending = false;
  String? _error;
  final Set<int> _seen = {};
  late final KkanyangLine _firstLine = KkanyangLines.next('chatFirst');
  late final String _hint = KkanyangLines.next('chatHint').text;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await widget.api.send('GET', ApiContract.aiCoachMessages);
      final list = (data!['messages'] as List)
          .map((e) => AiCoachMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      setState(() {
        _messages.clear();
        _messages.addAll(list);
        _seen
          ..clear()
          ..addAll(list.map((m) => m.messageId));
        _loading = false;
      });
      _scrollToBottom();
    } on ApiRequestError catch (e) {
      setState(() { _error = e.failure.displayMessage; _loading = false; });
    }
  }

  int _pendingId = -1;
  String _waiting = '';

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    _input.clear();
    final pending = AiCoachMessage(
      messageId: _pendingId--,
      role: 'user',
      content: text,
      createdAt: DateTime.now().toIso8601String(),
    );
    _waiting = KkanyangLines.next('chatWaiting').text;
    setState(() {
      _messages.add(pending);
      _sending = true;
    });
    _scrollToBottom();
    try {
      final data = await widget.api.send('POST', ApiContract.aiCoachMessages,
          body: {'content': text}, timeout: const Duration(seconds: 60));
      final userMsg = AiCoachMessage.fromJson(
          Map<String, dynamic>.from(data!['user_message'] as Map));
      final assistantMsg = AiCoachMessage.fromJson(
          Map<String, dynamic>.from(data['assistant_message'] as Map));
      if (!mounted) return;
      setState(() {
        final at = _messages.indexWhere((m) => m.messageId == pending.messageId);
        if (at >= 0) {
          _messages[at] = userMsg;
        } else {
          _messages.add(userMsg);
        }
        _messages.add(assistantMsg);
        _sending = false;
      });
      _scrollToBottom();
    } on ApiRequestError catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((m) => m.messageId == pending.messageId);
        _sending = false;
      });
      if (_input.text.isEmpty) _input.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.failure.displayMessage)));
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('인공지능 코치'),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '대화 지우기',
              onPressed: _clearChat,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessageList(colors)),
          _buildInput(colors),
        ],
      ),
    );
  }

  Widget _buildMessageList(ColorScheme colors) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: TextStyle(color: colors.error)),
            const SizedBox(height: 12),
            TextButton(onPressed: _loadMessages, child: const Text('다시 시도')),
          ],
        ),
      );
    }
    if (_messages.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KkanyangSaysTop(line: _firstLine, height: 150),
              const SizedBox(height: 18),
              Text(
                '체형, 운동, 건강에 대한 맞춤형 조언을 드려요.',
                style: TextStyle(fontSize: 13, color: colors.onSurface.withValues(alpha: 0.5)),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: _messages.length + (_sending ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == _messages.length) return _buildTypingIndicator(colors);
        return _buildBubble(_messages[i], colors, i);
      },
    );
  }

  Widget _buildBubble(AiCoachMessage msg, ColorScheme colors, int index) {
    final isUser = msg.role == 'user';
    final pain = !isUser &&
        index > 0 &&
        _messages[index - 1].role == 'user' &&
        mentionsPain(_messages[index - 1].content);
    final bubbleColor = isUser
        ? colors.primary
        : pain
            ? const Color(0xFFEEF4FF)
            : colors.surfaceContainerHighest;
    final bubble = Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: bubbleColor,
          border: pain ? Border.all(color: const Color(0xFFBFD0F5), width: 1.2) : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: Text(
          isUser ? msg.content : keepAll(msg.content),
          style: TextStyle(
            color: isUser ? colors.onPrimary : colors.onSurface,
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ),
    );
    final animate = !_seen.contains(msg.messageId);
    if (animate) _seen.add(msg.messageId);
    Widget row = isUser
        ? bubble
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 6, bottom: 4),
                child: KkanyangAvatar(size: 30),
              ),
              Flexible(child: bubble),
            ],
          );
    if (pain) {
      row = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 36, top: 8),
            child: Kkanyang(38, height: 104),
          ),
          row,
        ],
      );
    }
    if (!animate || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) return row;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(isUser ? 14 * (1 - t) : -14 * (1 - t), 10 * (1 - t)),
          child: Transform.scale(
            scale: 0.9 + 0.1 * t,
            alignment: isUser ? Alignment.bottomRight : Alignment.bottomLeft,
            child: child,
          ),
        ),
      ),
      child: row,
    );
  }

  Widget _buildTypingIndicator(ColorScheme colors) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.only(right: 6, bottom: 4),
          child: KkanyangAvatar(size: 30),
        ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  keepAll(_waiting),
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: colors.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const SizedBox(
                width: 28,
                height: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Dot(delay: 0),
                    _Dot(delay: 150),
                    _Dot(delay: 300),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInput(ColorScheme colors) {
    return Container(
      padding: EdgeInsets.only(
        left: 16, right: 8, top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 8,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              maxLines: 4,
              minLines: 1,
              maxLength: 500,
              buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: _hint,
                filled: true,
                fillColor: colors.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  Future<void> _clearChat() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('대화 내용 삭제'),
        content: const Text('AI 코치와의 대화 내용을 모두 삭제할까요?'),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(ctx, false),
            ),
            DialogChoice(
              child: const Text('삭제'),
              onPressed: () => Navigator.pop(ctx, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await widget.api.send('DELETE', ApiContract.aiCoachMessages);
      setState(() => _messages.clear());
    } on ApiRequestError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.failure.displayMessage)));
      }
    }
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.delay});
  final int delay;
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: Interval(widget.delay / 600.0, 1.0, curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
    );
  }
}
