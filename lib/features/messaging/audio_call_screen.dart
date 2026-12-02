import 'package:flutter/material.dart';

import 'chat_strings.dart';
import 'audio_call_service.dart';

class AudioCallScreen extends StatefulWidget {
  const AudioCallScreen({
    super.key,
    required this.service,
    required this.peerDisplayName,
    this.incomingOffer,
  });

  final AudioCallService service;
  final String peerDisplayName;
  final Map<String, dynamic>? incomingOffer;

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  bool _starting = true;
  bool _muted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.service.onChanged = () {
      if (mounted) setState(() => _muted = widget.service.isMuted);
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      if (widget.incomingOffer != null) {
        await widget.service.acceptIncomingCall(widget.incomingOffer!);
      } else {
        await widget.service.startOutgoingCall();
      }
    } catch (error) {
      if (mounted) setState(() => _error = ChatStrings.of(context).errorMessage(error));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ChatStrings.of(context);
    final theme = Theme.of(context);
    return ValueListenableBuilder<NavaCallState>(
      valueListenable: widget.service.state,
      builder: (context, state, _) {
        final status = switch (state) {
          NavaCallState.dialing || NavaCallState.ringing || NavaCallState.connecting =>
            strings.get('call_connecting'),
          NavaCallState.connected => strings.get('call_connected'),
          NavaCallState.failed => strings.get('call_failed'),
          NavaCallState.ended => strings.get('hang_up'),
          NavaCallState.idle => strings.get('call_connecting'),
        };
        return Scaffold(
          appBar: AppBar(title: Text(strings.get('start_call'))),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 54,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(Icons.person_outline, size: 56, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.peerDisplayName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Text(status, style: theme.textTheme.titleMedium),
                  if (_starting) ...[
                    const SizedBox(height: 22),
                    const CircularProgressIndicator(),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
                  ],
                  const SizedBox(height: 36),
                  Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: state == NavaCallState.ended || state == NavaCallState.failed
                            ? null
                            : () => widget.service.toggleMute().then((_) {
                                  if (mounted) setState(() => _muted = widget.service.isMuted);
                                }),
                        icon: Icon(_muted ? Icons.mic_off : Icons.mic),
                        label: Text(strings.get(_muted ? 'unmute' : 'mute')),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          foregroundColor: theme.colorScheme.onError,
                        ),
                        onPressed: () async {
                          await widget.service.hangUp();
                          if (mounted) Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.call_end),
                        label: Text(strings.get('hang_up')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Text(
                    strings.get('call_turn_note'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
