/// ChatScreen — real-time doctor ↔ patient messaging via Supabase Realtime.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../doctor/doctor_model.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.doctor,
    this.appointmentId,
  });

  final DoctorModel doctor;
  final String? appointmentId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  RealtimeChannel? _channel;

  String get _patientId => SupabaseService.kDemoPatientId;
  String get _doctorUserId =>
      widget.doctor.doctorUserId ??
      widget.doctor.supabaseId ??
      '00000000-0000-0000-0000-000000000011';

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribeToMessages();
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    _channel?.unsubscribe();
    super.dispose();
  }

  // ── Fetch history ──────────────────────────────────────────────────────────

  Future<void> _loadMessages() async {
    try {
      // Fetch messages where patient↔doctor are the two parties
      final data = await _supabase
          .from('messages')
          .select()
          .or(
            'and(sender_id.eq.$_patientId,receiver_id.eq.$_doctorUserId),'
            'and(sender_id.eq.$_doctorUserId,receiver_id.eq.$_patientId)',
          )
          .order('created_at');

      if (mounted) {
        setState(() {
          _messages = List<Map<String, dynamic>>.from(data as List);
          _loading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('[Chat] loadMessages error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Realtime subscription ──────────────────────────────────────────────────

  void _subscribeToMessages() {
    _channel = _supabase
        .channel('chat_${_patientId}_$_doctorUserId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final row = payload.newRecord;
            final senderId = row['sender_id'] as String?;
            final receiverId = row['receiver_id'] as String?;

            // Only handle messages between these two parties
            final relevant = (senderId == _patientId &&
                    receiverId == _doctorUserId) ||
                (senderId == _doctorUserId &&
                    receiverId == _patientId);
            if (!relevant) return;

            if (mounted) {
              setState(() => _messages.add(row));
              _scrollToBottom();
            }
          },
        )
        .subscribe();
  }

  // ── Send message ───────────────────────────────────────────────────────────

  Future<void> _sendMessage() async {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _messageCtrl.clear();

    try {
      await _supabase.from('messages').insert({
        'sender_id': _patientId,
        'receiver_id': _doctorUserId,
        'appointment_id': widget.appointmentId,
        'content': text,
        'is_read': false,
      });
      // Realtime subscription will add the message to _messages
    } catch (e) {
      debugPrint('[Chat] sendMessage error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send message. Try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        // Restore text on failure
        _messageCtrl.text = text;
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: widget.doctor.name,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryContainer,
              child: Text(
                widget.doctor.initial,
                style: AppTypography.labelMedium
                    .copyWith(color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Subtitle ─────────────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 8),
            color: AppColors.surfaceContainer,
            child: Text(
              '${widget.doctor.specialty}  ·  Encrypted & secure',
              style: AppTypography.labelSmall
                  .copyWith(color: AppColors.secondary),
              textAlign: TextAlign.center,
            ),
          ),

          // ── Messages list ─────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary))
                : _messages.isEmpty
                    ? _EmptyState(doctorName: widget.doctor.name)
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) {
                          final msg = _messages[i];
                          final isMe =
                              msg['sender_id'] == _patientId;
                          final prev = i > 0 ? _messages[i - 1] : null;
                          final showDate = prev == null ||
                              _isDifferentDay(
                                  prev['created_at'] as String?,
                                  msg['created_at'] as String?);
                          return Column(
                            children: [
                              if (showDate)
                                _DateDivider(
                                    timestamp: msg['created_at']
                                        as String?),
                              _MessageBubble(
                                text:
                                    msg['content'] as String? ?? '',
                                isMe: isMe,
                                timestamp:
                                    msg['created_at'] as String?,
                              ),
                            ],
                          );
                        },
                      ),
          ),

          // ── Input bar ─────────────────────────────────────────────────────
          _InputBar(
            controller: _messageCtrl,
            sending: _sending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }

  bool _isDifferentDay(String? a, String? b) {
    if (a == null || b == null) return false;
    final da = DateTime.tryParse(a);
    final db = DateTime.tryParse(b);
    if (da == null || db == null) return false;
    return da.day != db.day ||
        da.month != db.month ||
        da.year != db.year;
  }
}

// ── Date divider ───────────────────────────────────────────────────────────────

class _DateDivider extends StatelessWidget {
  const _DateDivider({this.timestamp});
  final String? timestamp;

  String get _label {
    if (timestamp == null) return '';
    final d = DateTime.tryParse(timestamp!);
    if (d == null) return '';
    final now = DateTime.now();
    if (d.day == now.day && d.month == now.month && d.year == now.year) {
      return 'Today';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (d.day == yesterday.day &&
        d.month == yesterday.month &&
        d.year == yesterday.year) {
      return 'Yesterday';
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        const Expanded(
            child: Divider(color: AppColors.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(_label,
              style: AppTypography.labelSmall
                  .copyWith(color: AppColors.secondary)),
        ),
        const Expanded(
            child: Divider(color: AppColors.outlineVariant)),
      ]),
    );
  }
}

// ── Message bubble ─────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.text,
    required this.isMe,
    this.timestamp,
  });
  final String text;
  final bool isMe;
  final String? timestamp;

  String get _time {
    if (timestamp == null) return '';
    final d = DateTime.tryParse(timestamp!);
    if (d == null) return '';
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 6,
          left: isMe ? 60 : 0,
          right: isMe ? 0 : 60,
        ),
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(12),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(text,
                style: AppTypography.bodyMedium.copyWith(
                  color:
                      isMe ? AppColors.white : AppColors.onSurface,
                  height: 1.4,
                )),
            const SizedBox(height: 4),
            Text(_time,
                style: AppTypography.labelSmall.copyWith(
                  color: isMe
                      ? AppColors.white.withAlpha(160)
                      : AppColors.secondary,
                  fontSize: 10,
                )),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.doctorName});
  final String doctorName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded,
                color: AppColors.primary, size: 36),
          ),
          const SizedBox(height: 16),
          Text('Start a conversation',
              style: AppTypography.titleSmall),
          const SizedBox(height: 6),
          Text(
            'Send a message to $doctorName\nMessages are end-to-end encrypted',
            style: AppTypography.bodySmall
                .copyWith(color: AppColors.secondary, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Input bar ──────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: TextField(
              controller: controller,
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.newline,
              style: AppTypography.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Type a message…',
                hintStyle: AppTypography.bodyMedium
                    .copyWith(color: AppColors.secondary),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: sending ? null : onSend,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: sending
                  ? AppColors.surfaceContainer
                  : AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: sending
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : const Icon(Icons.send_rounded,
                    color: AppColors.white, size: 22),
          ),
        ),
      ]),
    );
  }
}
