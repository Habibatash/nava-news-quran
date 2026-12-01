import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum NavaCallState { idle, dialing, ringing, connecting, connected, ended, failed }

class AudioCallService {
  final ValueNotifier<NavaCallState> state =
      ValueNotifier<NavaCallState>(NavaCallState.idle);

  RealtimeChannel? _channel;
  Future<void>? _initializeFuture;
  RTCPeerConnection? _peer;
  MediaStream? _localStream;
  String? _peerUserId;
  bool _disposed = false;
  bool _muted = false;
  final List<RTCIceCandidate> _queuedCandidates = [];

  bool get isMuted => _muted;
  VoidCallback? onChanged;
  ValueChanged<Map<String, dynamic>>? onIncomingOffer;

  Future<void> initialize({
    required String conversationId,
    required String peerUserId,
  }) {
    final current = _initializeFuture;
    if (current != null) return current;

    final pending = _initialize(
      conversationId: conversationId,
      peerUserId: peerUserId,
    );
    _initializeFuture = pending;
    return pending.catchError((Object error) {
      _initializeFuture = null;
      throw error;
    });
  }

  Future<void> _initialize({
    required String conversationId,
    required String peerUserId,
  }) async {
    if (Supabase.instance.client.auth.currentUser == null) {
      throw StateError('Sign in is required for calls.');
    }
    _peerUserId = peerUserId;

    final channel = Supabase.instance.client.channel(
      'nava-call:$conversationId',
      opts: const RealtimeChannelConfig(private: true),
    );
    channel.onBroadcast(
      event: 'rtc_signal',
      callback: (envelope) {
        final raw = envelope['payload'];
        if (raw is Map) {
          unawaited(_handleSignal(Map<String, dynamic>.from(raw)));
        }
      },
    );
    _channel = channel;

    final joined = Completer<void>();
    channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed && !joined.isCompleted) {
        joined.complete();
      } else if ((status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) &&
          !joined.isCompleted) {
        joined.completeError(error ?? StateError('Call channel could not be joined.'));
      }
    });
    try {
      await joined.future.timeout(const Duration(seconds: 12));
    } catch (_) {
      state.value = NavaCallState.failed;
      _channel = null;
      await Supabase.instance.client.removeChannel(channel);
      throw StateError(
        'Private call channel is unavailable. Apply the messaging migration and enable private Realtime access.',
      );
    }
  }

  Future<void> startOutgoingCall() async {
    state.value = NavaCallState.dialing;
    try {
      await _createPeerConnection();
      final offer = await _peer!.createOffer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 0,
      });
      await _peer!.setLocalDescription(offer);
      await _sendSignal({
        'type': 'offer',
        'sdp': offer.sdp,
        'descriptionType': offer.type,
      });
    } catch (_) {
      state.value = NavaCallState.failed;
      await _releaseMedia();
      rethrow;
    }
  }

  Future<void> acceptIncomingCall(Map<String, dynamic> offer) async {
    state.value = NavaCallState.connecting;
    try {
      await _createPeerConnection();
      final sdp = offer['sdp'] as String?;
      if (sdp == null || sdp.isEmpty) throw StateError('Call offer is incomplete.');
      await _peer!.setRemoteDescription(
        RTCSessionDescription(sdp, offer['descriptionType'] as String? ?? 'offer'),
      );
      await _applyQueuedCandidates();
      final answer = await _peer!.createAnswer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 0,
      });
      await _peer!.setLocalDescription(answer);
      await _sendSignal({
        'type': 'answer',
        'sdp': answer.sdp,
        'descriptionType': answer.type,
      });
    } catch (_) {
      state.value = NavaCallState.failed;
      await _releaseMedia();
      rethrow;
    }
  }

  Future<void> rejectIncomingCall() async {
    try {
      await _sendSignal({'type': 'reject'});
    } finally {
      state.value = NavaCallState.ended;
      await _releaseMedia();
    }
  }

  Future<List<Map<String, dynamic>>> _iceServers() async {
    final servers = <Map<String, dynamic>>[
      {'urls': 'stun:stun.l.google.com:19302'},
    ];
    try {
      final response = await Supabase.instance.client.functions.invoke('nava-ice-servers');
      final data = response.data;
      if (data is Map && data['iceServers'] is List) {
        for (final server in data['iceServers'] as List) {
          if (server is Map && server['urls'] != null) {
            servers.add(Map<String, dynamic>.from(server));
          }
        }
      }
    } catch (_) {
      // STUN remains available for networks that do not require a TURN relay.
    }
    return servers;
  }

  Future<void> _createPeerConnection() async {
    if (_peer != null) return;

    final peer = await createPeerConnection({
      'iceServers': await _iceServers(),
      'sdpSemantics': 'unified-plan',
    });
    _peer = peer;

    peer.onConnectionState = (connectionState) {
      final value = connectionState.toString().toLowerCase();
      if (value.endsWith('connected')) {
        state.value = NavaCallState.connected;
      } else if (value.endsWith('failed')) {
        state.value = NavaCallState.failed;
      } else if (value.endsWith('disconnected') || value.endsWith('closed')) {
        if (state.value != NavaCallState.ended) state.value = NavaCallState.ended;
      }
    };

    peer.onIceCandidate = (candidate) {
      final value = candidate.candidate;
      if (value == null || value.isEmpty) return;
      unawaited(_sendSignal({
        'type': 'ice',
        'candidate': value,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      }));
    };

    final stream = await navigator.mediaDevices.getUserMedia({
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': false,
    });
    _localStream = stream;
    for (final track in stream.getAudioTracks()) {
      await peer.addTrack(track, stream);
    }
    peer.onTrack = (_) {
      // Native audio routing handles incoming call sound; no video view is used.
    };
  }

  Future<void> _handleSignal(Map<String, dynamic> signal) async {
    if (_disposed) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null ||
        signal['toUserId'] != userId ||
        signal['fromUserId'] != _peerUserId) {
      return;
    }

    try {
      switch (signal['type']) {
        case 'offer':
          state.value = NavaCallState.ringing;
          onIncomingOffer?.call(signal);
          break;
        case 'answer':
          final sdp = signal['sdp'] as String?;
          if (_peer != null && sdp != null) {
            await _peer!.setRemoteDescription(
              RTCSessionDescription(sdp, signal['descriptionType'] as String? ?? 'answer'),
            );
            await _applyQueuedCandidates();
            state.value = NavaCallState.connecting;
          }
          break;
        case 'ice':
          final value = signal['candidate'] as String?;
          if (value == null) return;
          final candidate = RTCIceCandidate(
            value,
            signal['sdpMid'] as String?,
            (signal['sdpMLineIndex'] as num?)?.toInt(),
          );
          if (_peer != null && await _peer!.getRemoteDescription() != null) {
            await _peer!.addCandidate(candidate);
          } else {
            _queuedCandidates.add(candidate);
          }
          break;
        case 'reject':
        case 'end':
          state.value = NavaCallState.ended;
          await _releaseMedia();
          break;
      }
    } catch (_) {
      state.value = NavaCallState.failed;
      await _releaseMedia();
    }
  }

  Future<void> _applyQueuedCandidates() async {
    final peer = _peer;
    if (peer == null) return;
    for (final candidate in List<RTCIceCandidate>.from(_queuedCandidates)) {
      await peer.addCandidate(candidate);
    }
    _queuedCandidates.clear();
  }

  Future<void> _sendSignal(Map<String, dynamic> signal) async {
    final channel = _channel;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final peerId = _peerUserId;
    if (channel == null || userId == null || peerId == null) {
      throw StateError('Private call channel is not ready.');
    }
    await channel.sendBroadcastMessage(
      event: 'rtc_signal',
      payload: {
        ...signal,
        'fromUserId': userId,
        'toUserId': peerId,
        'sentAt': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<void> toggleMute() async {
    final stream = _localStream;
    if (stream == null) return;
    _muted = !_muted;
    for (final track in stream.getAudioTracks()) {
      track.enabled = !_muted;
    }
    onChanged?.call();
  }

  Future<void> hangUp() async {
    if (state.value != NavaCallState.ended) {
      try {
        await _sendSignal({'type': 'end'});
      } catch (_) {
        // Local cleanup still runs when the network has already dropped.
      }
    }
    state.value = NavaCallState.ended;
    await _releaseMedia();
  }

  Future<void> _releaseMedia() async {
    final peer = _peer;
    _peer = null;
    if (peer != null) {
      try {
        await peer.close();
        await peer.dispose();
      } catch (_) {}
    }
    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        await track.stop();
      }
      await stream.dispose();
    }
    _queuedCandidates.clear();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _releaseMedia();
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      await Supabase.instance.client.removeChannel(channel);
    }
    state.dispose();
  }
}
