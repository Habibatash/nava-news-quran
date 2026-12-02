import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'chat_strings.dart';
import 'audio_call_screen.dart';
import 'audio_call_service.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({super.key, required this.conversation});

  final ChatConversation conversation;

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final ChatRepository _repository = ChatRepository();
  final TextEditingController _messageController = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  late final AudioCallService _callService;
  late final Stream<List<ChatMessage>> _messages;

  bool _sending = false;
  bool _recording = false;
  bool _handlingIncomingCall = false;
  int _recordedSeconds = 0;
  String? _recordPath;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _messages = _repository.watchMessages(widget.conversation.id);
    _callService = AudioCallService();
    _callService.onIncomingOffer = _handleIncomingOffer;
    unawaited(_callService.initialize(
      conversationId: widget.conversation.id,
      peerUserId: widget.conversation.peerUserId,
    ).catchError((Object error) {
      if (mounted) _toast(ChatStrings.of(context).get('call_failed'));
    }));
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _messageController.dispose();
    if (_recording) unawaited(_recorder.cancel());
    unawaited(_recorder.dispose());
    unawaited(_callService.dispose());
    super.dispose();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _sendText() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _repository.sendTextMessage(
        conversationId: widget.conversation.id,
        body: text,
      );
      _messageController.clear();
    } catch (_) {
      if (mounted) _toast(ChatStrings.of(context).get('message_error'));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startRecording() async {
    final strings = ChatStrings.of(context);
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        _toast(strings.get('voice_permission'));
        return;
      }
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/nava_voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 44100,
        ),
        path: path,
      );
      if (!mounted) return;
      setState(() {
        _recordPath = path;
        _recordedSeconds = 0;
        _recording = true;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() => _recordedSeconds++);
        if (_recordedSeconds >= 90) unawaited(_stopAndSendVoice());
      });
    } catch (error) {
      if (mounted) _toast(ChatStrings.of(context).errorMessage(error));
    }
  }

  Future<void> _stopAndSendVoice() async {
    if (!_recording || _sending) return;
    _recordTimer?.cancel();
    setState(() {
      _recording = false;
      _sending = true;
    });
    try {
      final path = await _recorder.stop() ?? _recordPath;
      if (path == null) throw StateError('Recording file was not created.');
      final file = File(path);
      final bytes = await file.readAsBytes();
      await _repository.sendVoiceMessage(
        conversationId: widget.conversation.id,
        bytes: bytes,
        durationSeconds: _recordedSeconds.clamp(1, 90).toInt(),
      );
      await file.delete().catchError((_) => file);
    } catch (error) {
      if (mounted) _toast(ChatStrings.of(context).errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _recordPath = null;
          _recordedSeconds = 0;
        });
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    await _recorder.cancel();
    final path = _recordPath;
    if (path != null) await File(path).delete().catchError((_) => File(path));
    if (mounted) {
      setState(() {
        _recording = false;
        _recordPath = null;
        _recordedSeconds = 0;
      });
    }
  }

  Future<void> _startCall() async {
    try {
      await _callService.initialize(
        conversationId: widget.conversation.id,
        peerUserId: widget.conversation.peerUserId,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => AudioCallScreen(
            service: _callService,
            peerDisplayName: widget.conversation.peerDisplayName,
          ),
        ),
      );
    } catch (_) {
      if (mounted) _toast(ChatStrings.of(context).get('call_failed'));
    }
  }

  Future<void> _handleIncomingOffer(Map<String, dynamic> offer) async {
    if (!mounted || _handlingIncomingCall) return;
    _handlingIncomingCall = true;
    final strings = ChatStrings.of(context);
    final accept = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.get('incoming_call')),
        content: Text(widget.conversation.peerDisplayName),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.get('decline')),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.call),
            label: Text(strings.get('answer')),
          ),
        ],
      ),
    );
    _handlingIncomingCall = false;
    if (!mounted) return;
    if (accept == true) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => AudioCallScreen(
            service: _callService,
            peerDisplayName: widget.conversation.peerDisplayName,
            incomingOffer: offer,
          ),
        ),
      );
    } else {
      await _callService.rejectIncomingCall();
    }
  }

  Future<void> _showConversationActions() async {
    final strings = ChatStrings.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.block_outlined),
              title: Text(strings.get('block')),
              onTap: () => Navigator.pop(sheetContext, 'block'),
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(strings.get('report')),
              onTap: () => Navigator.pop(sheetContext, 'report'),
            ),
          ],
        ),
      ),
    );

    if (action == 'block') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.get('block')),
          content: Text(strings.get('confirm_block')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.get('close'))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.get('block'))),
          ],
        ),
      );
      if (confirm == true) {
        try {
          await _repository.blockUser(widget.conversation.peerUserId);
          if (mounted) {
            _toast(strings.get('blocked'));
            Navigator.of(context).pop();
          }
        } catch (_) {
          _toast(strings.get('message_error'));
        }
      }
    } else if (action == 'report') {
      final controller = TextEditingController();
      final reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.get('report')),
          content: TextField(
            controller: controller,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: InputDecoration(hintText: strings.get('report_reason')),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.get('close'))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: Text(strings.get('report'))),
          ],
        ),
      );
      controller.dispose();
      if (reason != null) {
        try {
          await _repository.reportUser(
            targetUserId: widget.conversation.peerUserId,
            reason: reason,
          );
          if (mounted) _toast(strings.get('report_sent'));
        } catch (error) {
          if (mounted) _toast(ChatStrings.of(context).errorMessage(error));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ChatStrings.of(context);
    final theme = Theme.of(context);
    final currentUserId = _repository.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.conversation.peerDisplayName),
            Text(
              '@${widget.conversation.peerUsername}',
              style: theme.textTheme.labelSmall?.copyWith(color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: strings.get('start_call'),
            onPressed: _startCall,
            icon: const Icon(Icons.call_outlined),
          ),
          IconButton(
            tooltip: strings.get('conversation_actions'),
            onPressed: _showConversationActions,
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.ChatStrings.of(context).errorMessage(error)));
                }
                final messages = snapshot.data ?? const <ChatMessage>[];
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      strings.get('no_chats'),
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];
                    final isMine = message.senderId == currentUserId;
                    return Align(
                      alignment: isMine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                        child: message.kind == 'voice'
                            ? _VoiceMessageBubble(message: message, repository: _repository, isMine: isMine)
                            : Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isMine
                                      ? theme.colorScheme.primaryContainer
                                      : theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(message.body ?? ''),
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: _recording
                  ? Row(
                      children: [
                        IconButton(
                          tooltip: strings.get('close'),
                          onPressed: _cancelRecording,
                          icon: const Icon(Icons.close),
                        ),
                        Expanded(
                          child: Text(
                            '${strings.get('recording')}  ${_recordedSeconds}s / 90s',
                            style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w800),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _sending ? null : _stopAndSendVoice,
                          icon: const Icon(Icons.send),
                          label: Text(strings.get('stop_send')),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: strings.get('record_voice'),
                          onPressed: _sending ? null : _startRecording,
                          icon: const Icon(Icons.mic_none_rounded),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            minLines: 1,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: strings.get('write_message'),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            onSubmitted: (_) => _sendText(),
                          ),
                        ),
                        const SizedBox(width: 7),
                        IconButton.filled(
                          onPressed: _sending ? null : _sendText,
                          icon: _sending
                              ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send_rounded),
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

class _VoiceMessageBubble extends StatefulWidget {
  const _VoiceMessageBubble({
    required this.message,
    required this.repository,
    required this.isMine,
  });

  final ChatMessage message;
  final ChatRepository repository;
  final bool isMine;

  @override
  State<_VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends State<_VoiceMessageBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _loading = false;
  bool _playing = false;
  StreamSubscription<PlayerState>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _player.playerStateStream.listen((state) {
      if (mounted) setState(() => _playing = state.playing);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_loading) return;
    if (_playing) {
      await _player.pause();
      return;
    }
    setState(() => _loading = true);
    try {
      if (_player.processingState == ProcessingState.idle) {
        final path = widget.message.audioPath;
        if (path == null) throw StateError('Voice note is unavailable.');
        final url = await widget.repository.signedVoiceUrl(path);
        await _player.setUrl(url);
      }
      await _player.play();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ChatStrings.of(context).get('message_error'))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ChatStrings.of(context);
    final theme = Theme.of(context);
    final seconds = widget.message.durationSeconds ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: widget.isMine
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: _toggle,
            icon: _loading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(_playing ? Icons.pause_circle_filled : Icons.play_circle_fill),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.get('voice_note'), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                '${seconds}s',
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
