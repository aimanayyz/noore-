import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/call_config.dart';
import '../theme/app_theme.dart';
import '../widgets/rings_emblem.dart';
import '../widgets/rishta_button.dart';

class CallRoomScreen extends StatefulWidget {
  const CallRoomScreen({
    super.key,
    required this.callId,
    required this.userId,
    required this.userName,
    required this.peerName,
  });
  final String callId;
  final String userId;
  final String userName;
  final String peerName;

  @override
  State<CallRoomScreen> createState() => _CallRoomScreenState();
}

class _CallRoomScreenState extends State<CallRoomScreen> {
  final _local = RTCVideoRenderer();
  final _remote = RTCVideoRenderer();
  final _client = Supabase.instance.client;

  RTCPeerConnection? _pc;
  MediaStream? _stream;
  RealtimeChannel? _ch;

  final List<RTCIceCandidate> _pendingIce = [];
  final List<RTCIceCandidate> _localIce = [];
  bool _remoteSet = false;
  bool _offered = false;
  bool _closed = false;

  String _status = 'Starting camera...';
  String? _error;
  bool _connected = false;
  bool _failed = false;
  bool _hasRemote = false;
  bool _muted = false;
  bool _camOff = false;
  bool _speaker = true;
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }

  // ───────────── shuru karna ─────────────

  Future<void> _start() async {
    try {
      await _local.initialize();
      await _remote.initialize();

      _stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {'facingMode': 'user'},
      });
      _local.srcObject = _stream;
      try {
        await Helper.setSpeakerphoneOn(true);
      } catch (_) {}

      final pc = await createPeerConnection({
        'iceServers': kIceServers,
        'sdpSemantics': 'unified-plan',
        'iceCandidatePoolSize': 10,
      });
      _pc = pc;
      for (final t in _stream!.getTracks()) {
        await pc.addTrack(t, _stream!);
      }

      pc.onIceCandidate = (RTCIceCandidate c) {
        if (c.candidate != null) {
          _localIce.add(c);
          _sendCandidate(c);
        }
      };
      pc.onTrack = (RTCTrackEvent e) {
        if (e.streams.isNotEmpty) {
          _remote.srcObject = e.streams.first;
          if (mounted) setState(() => _hasRemote = true);
        }
      };
      pc.onConnectionState = _onConnection;

      if (!mounted || _closed) return;
      setState(() => _status = 'Waiting for ${widget.peerName} to join...');
      _openChannel();
    } catch (_) {
      if (mounted) {
        setState(() => _error =
        'We could not start your camera or microphone. Allow access to both in your phone Settings, then try again.');
      }
    }
  }

  void _sendCandidate(RTCIceCandidate c) {
    _send({
      'kind': 'ice',
      'candidate': c.candidate,
      'sdpMid': c.sdpMid,
      'sdpMLineIndex': c.sdpMLineIndex,
    });
  }

  void _onConnection(RTCPeerConnectionState s) {
    if (!mounted || _closed) return;
    switch (s) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
        setState(() {
          _connected = true;
          _failed = false;
          _status = 'Connected';
        });
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        setState(() => _status = 'Connection unstable...');
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        setState(() {
          _connected = false;
          _failed = true;
          _status = 'Could not connect';
        });
        break;
      default:
        break;
    }
  }

  // ───────────── signaling (Supabase Realtime) ─────────────

  void _openChannel() {
    final ch = _client.channel('call_${widget.callId}');
    _ch = ch;
    ch.onBroadcast(event: 'signal', callback: _onSignal).subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        _send({'kind': 'hello', 'reply': false});
        // Connect hone tak periodic handshake pings taake dono devices ek doosre ko dhoond lein
        Timer.periodic(const Duration(seconds: 2), (t) {
          if (_closed || _connected) {
            t.cancel();
            return;
          }
          _send({'kind': 'hello', 'reply': false});
        });
      } else if (status == RealtimeSubscribeStatus.channelError ||
          status == RealtimeSubscribeStatus.timedOut) {
        if (mounted && !_closed) {
          setState(() => _status = 'Connection problem. Check your internet.');
        }
      }
    });
  }

  Future<void> _send(Map<String, dynamic> data) async {
    final ch = _ch;
    if (ch == null || _closed) return;
    try {
      await ch.sendBroadcastMessage(
        event: 'signal',
        payload: {...data, 'from': widget.userId},
      );
    } catch (_) {}
  }

  void _onSignal(Map<String, dynamic> raw) {
    final data = raw['payload'] is Map
        ? Map<String, dynamic>.from(raw['payload'] as Map)
        : raw;
    if (data['from'] == widget.userId) return;
    _handle(data);
  }

  String? _localSdp;
  String? _localSdpType;

  Future<void> _handle(Map<String, dynamic> d) async {
    final pc = _pc;
    if (pc == null || _closed) return;
    try {
      switch (d['kind']) {
        case 'hello':
          final from = d['from'].toString();
          if (d['reply'] != true) {
            await _send({'kind': 'hello', 'reply': true});
          }
          final isOfferer = widget.userId.compareTo(from) < 0;
          if (isOfferer) {
            if (!_offered) {
              _offered = true;
              await _makeOffer();
            } else if (_localSdp != null && !_remoteSet) {
              await _send({
                'kind': 'offer',
                'sdp': _localSdp,
                'sdpType': _localSdpType,
              });
              for (final c in _localIce) {
                _sendCandidate(c);
              }
            }
          }
          break;
        case 'offer':
          if (mounted) setState(() => _status = 'Connecting...');
          await pc.setRemoteDescription(RTCSessionDescription(
              d['sdp'] as String, d['sdpType'] as String));
          _remoteSet = true;
          await _flushIce();
          final answer = await pc.createAnswer();
          await pc.setLocalDescription(answer);
          _localSdp = answer.sdp;
          _localSdpType = answer.type;
          await _send({
            'kind': 'answer',
            'sdp': answer.sdp,
            'sdpType': answer.type,
          });
          for (final c in _localIce) {
            _sendCandidate(c);
          }
          break;
        case 'answer':
          await pc.setRemoteDescription(RTCSessionDescription(
              d['sdp'] as String, d['sdpType'] as String));
          _remoteSet = true;
          await _flushIce();
          for (final c in _localIce) {
            _sendCandidate(c);
          }
          break;
        case 'ice':
          final c = RTCIceCandidate(
            d['candidate'] as String?,
            d['sdpMid'] as String?,
            (d['sdpMLineIndex'] as num?)?.toInt(),
          );
          if (_remoteSet) {
            await pc.addCandidate(c);
          } else {
            _pendingIce.add(c);
          }
          break;
        case 'bye':
          _timer?.cancel();
          if (mounted) {
            setState(() {
              _connected = false;
              _status = '${widget.peerName} left the call';
            });
          }
          break;
      }
    } catch (_) {}
  }

  Future<void> _makeOffer() async {
    final pc = _pc;
    if (pc == null) return;
    if (mounted) setState(() => _status = 'Connecting...');
    final offer = await pc.createOffer();
    await pc.setLocalDescription(offer);
    _localSdp = offer.sdp;
    _localSdpType = offer.type;
    await _send({'kind': 'offer', 'sdp': offer.sdp, 'sdpType': offer.type});
  }

  Future<void> _flushIce() async {
    final pc = _pc;
    if (pc == null) return;
    for (final c in List<RTCIceCandidate>.from(_pendingIce)) {
      try {
        await pc.addCandidate(c);
      } catch (_) {}
    }
    _pendingIce.clear();
  }

  // ───────────── controls ─────────────

  void _toggleMute() {
    setState(() => _muted = !_muted);
    for (final t in _stream?.getAudioTracks() ?? <MediaStreamTrack>[]) {
      t.enabled = !_muted;
    }
  }

  void _toggleCam() {
    setState(() => _camOff = !_camOff);
    for (final t in _stream?.getVideoTracks() ?? <MediaStreamTrack>[]) {
      t.enabled = !_camOff;
    }
  }

  Future<void> _flip() async {
    final v = _stream?.getVideoTracks() ?? <MediaStreamTrack>[];
    if (v.isNotEmpty) {
      try {
        await Helper.switchCamera(v.first);
      } catch (_) {}
    }
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speaker = !_speaker);
    try {
      await Helper.setSpeakerphoneOn(_speaker);
    } catch (_) {}
  }

  // ───────────── safai ─────────────

  Future<void> _cleanup() async {
    if (_closed) return;
    _closed = true;
    _timer?.cancel();
    try {
      await _ch?.sendBroadcastMessage(
        event: 'signal',
        payload: {'kind': 'bye', 'from': widget.userId},
      );
    } catch (_) {}
    try {
      if (_ch != null) await _client.removeChannel(_ch!);
    } catch (_) {}
    try {
      for (final t in _stream?.getTracks() ?? <MediaStreamTrack>[]) {
        await t.stop();
      }
      await _stream?.dispose();
    } catch (_) {}
    try {
      await _pc?.close();
      await _pc?.dispose();
    } catch (_) {}
    try {
      _local.srcObject = null;
      _remote.srcObject = null;
      await _local.dispose();
      await _remote.dispose();
    } catch (_) {}
  }

  // ───────────── UI ─────────────

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Widget _waiting() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.burgundy, AppColors.burgundyDeep],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RingsEmblem(size: 120, onDark: true),
              const SizedBox(height: 18),
              Text(_status,
                  textAlign: TextAlign.center,
                  style: AppText.display(26, color: AppColors.ivory)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.ivory,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Camera or microphone blocked',
                      textAlign: TextAlign.center,
                      style: AppText.display(32)),
                  const SizedBox(height: 10),
                  Text(_error!,
                      textAlign: TextAlign.center, style: AppText.body(14.5)),
                  const SizedBox(height: 22),
                  RishtaButton(
                    label: 'Go back',
                    width: 200,
                    height: 52,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_hasRemote && _connected || _hasRemote)
            RTCVideoView(
              _remote,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          else
            _waiting(),

          // upar aur neeche ka halka andhera taake text saaf dikhe
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withAlpha(140),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withAlpha(160),
                  ],
                  stops: const [0, 0.22, 0.7, 1],
                ),
              ),
            ),
          ),

          Positioned(
            top: top + 12,
            left: 20,
            right: 140,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.peerName,
                    style: AppText.display(30, color: Colors.white)),
                Text(_connected ? _fmt(_seconds) : _status,
                    style: AppText.body(13,
                        weight: FontWeight.w700,
                        color: Colors.white.withAlpha(210))),
              ],
            ),
          ),

          // apni choti video
          Positioned(
            top: top + 12,
            right: 16,
            width: 104,
            height: 150,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.burgundyDeep,
                  border: Border.all(color: AppColors.gold, width: 1.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _camOff
                    ? const Center(
                    child: Icon(Icons.videocam_off_rounded,
                        color: AppColors.goldLight, size: 28))
                    : RTCVideoView(
                  _local,
                  mirror: true,
                  objectFit:
                  RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            ),
          ),

          if (_failed)
            Positioned(
              left: 20,
              right: 20,
              bottom: 150,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.ivory.withAlpha(235),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Your network is blocking a direct call. Switch to mobile data/hotspot or tap retry.',
                      style: AppText.body(13, weight: FontWeight.w700, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _failed = false;
                          _status = 'Retrying connection...';
                        });
                        _send({'kind': 'hello', 'reply': false});
                        _makeOffer();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.burgundy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Retry Connection',
                          style: AppText.body(13, color: Colors.white, weight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Ctrl(
                      icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      on: _muted,
                      onTap: _toggleMute,
                    ),
                    _Ctrl(
                      icon: _camOff
                          ? Icons.videocam_off_rounded
                          : Icons.videocam_rounded,
                      on: _camOff,
                      onTap: _toggleCam,
                    ),
                    _Ctrl(icon: Icons.cameraswitch_rounded, onTap: _flip),
                    _Ctrl(
                      icon: _speaker
                          ? Icons.volume_up_rounded
                          : Icons.hearing_rounded,
                      on: !_speaker,
                      onTap: _toggleSpeaker,
                    ),
                    _Ctrl(
                      icon: Icons.call_end_rounded,
                      danger: true,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ctrl extends StatelessWidget {
  const _Ctrl({
    required this.icon,
    required this.onTap,
    this.on = false,
    this.danger = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final bool on;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color bg = danger
        ? const Color(0xFFC62828)
        : (on ? Colors.white : Colors.white.withAlpha(45));
    final Color fg = danger
        ? Colors.white
        : (on ? AppColors.burgundy : Colors.white);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
        child: Icon(icon, color: fg, size: 26),
      ),
    );
  }
}