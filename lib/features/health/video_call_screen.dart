/// VideoCallScreen — real Agora RTC Engine v6 video call.
///
/// Channel naming: 'swasthya_{doctor.id}'  (e.g. swasthya_doc_001)
/// To join from a second device/app, use the same channel ID shown on screen.
///
/// Setup:
///   1. Add ApiKeys.agoraAppId in lib/core/constants/api_keys.dart
///   2. For production, generate a token from your backend and pass it below.
///      For testing, leave token as '' (only works with disabled token auth).
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/api_keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../doctor/doctor_model.dart';

class VideoCallScreen extends StatefulWidget {
  const VideoCallScreen({super.key, required this.doctor});
  final DoctorModel doctor;

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  // ── Engine & state ─────────────────────────────────────────────────────────
  RtcEngine? _engine;        // nullable — may not init if permissions denied
  bool _isEngineReady = false;
  bool _isConnecting = true;
  bool _remoteJoined = false;
  int? _remoteUid;
  String? _errorMessage;

  // ── Controls ───────────────────────────────────────────────────────────────
  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _isSpeakerOn = true;

  // ── Call timer ─────────────────────────────────────────────────────────────
  int _callDurationSeconds = 0;
  Timer? _durationTimer;

  // Channel ID matches the web demo format — e.g. swasthyasetu_doc_001
  String get _channelId => 'swasthyasetu_${widget.doctor.id}';

  @override
  void initState() {
    super.initState();
    _initCall();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    if (_isEngineReady && _engine != null) {
      _engine!.leaveChannel();
      _engine!.release();
    }
    super.dispose();
  }

  // ── Initialisation ─────────────────────────────────────────────────────────
  Future<void> _initCall() async {
    // 1. Request camera + microphone permissions
    final statuses =
        await [Permission.camera, Permission.microphone].request();

    if (statuses[Permission.camera] != PermissionStatus.granted ||
        statuses[Permission.microphone] != PermissionStatus.granted) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _errorMessage =
              'Camera and microphone permissions are required.\n\nPlease grant them in Settings and try again.';
        });
      }
      return;
    }

    // 2. Create engine
    _engine = createAgoraRtcEngine();

    // 3. Initialise with App ID
    try {
      await _engine!.initialize(RtcEngineContext(
        appId: ApiKeys.agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));
      debugPrint('[Agora] Engine initialised — appId: ${ApiKeys.agoraAppId}');
    } catch (e) {
      debugPrint('[Agora] Init failed: $e');
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _errorMessage = 'Video engine error: $e';
        });
      }
      return;
    }

    // 4. Register event handler
    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          debugPrint('[Agora] ✓ Joined channel: ${connection.channelId}');
          if (mounted) setState(() => _isConnecting = false);
        },
        onUserJoined:
            (RtcConnection connection, int remoteUid, int elapsed) {
          debugPrint('[Agora] ✓ Remote joined uid=$remoteUid');
          if (mounted) {
            setState(() {
              _remoteUid = remoteUid;
              _remoteJoined = true;
            });
            _startTimer();
          }
        },
        onUserOffline: (RtcConnection connection, int remoteUid,
            UserOfflineReasonType reason) {
          debugPrint('[Agora] Remote left uid=$remoteUid');
          if (mounted) {
            setState(() {
              _remoteUid = null;
              _remoteJoined = false;
            });
            _durationTimer?.cancel();
          }
        },
        onError: (ErrorCodeType err, String msg) {
          debugPrint('[Agora] ✗ Error $err: $msg');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Call error [$err]: $msg'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.red[800],
              ),
            );
          }
        },
      ),
    );

    // 5. Enable video + audio
    await _engine!.enableVideo();
    await _engine!.enableAudio();
    await _engine!.startPreview();
    await _engine!.setEnableSpeakerphone(_isSpeakerOn);

    // 6. Join channel — token '' works when Agora project has "No certificate" mode
    debugPrint('[Agora] Joining channel: $_channelId');
    await _engine!.joinChannel(
      token: '',
      channelId: _channelId,
      uid: 0,
      options: const ChannelMediaOptions(
        autoSubscribeAudio: true,
        autoSubscribeVideo: true,
        publishCameraTrack: true,
        publishMicrophoneTrack: true,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );

    if (mounted) setState(() => _isEngineReady = true);
  }

  // ── Timer ──────────────────────────────────────────────────────────────────
  void _startTimer() {
    _durationTimer =
        Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callDurationSeconds++);
    });
  }

  String get _formattedDuration {
    final m = (_callDurationSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_callDurationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── Control actions ────────────────────────────────────────────────────────
  Future<void> _toggleMute() async {
    setState(() => _isMuted = !_isMuted);
    await _engine?.muteLocalAudioStream(_isMuted);
  }

  Future<void> _toggleCamera() async {
    setState(() => _isCameraOff = !_isCameraOff);
    await _engine?.muteLocalVideoStream(_isCameraOff);
  }

  Future<void> _switchCamera() async {
    await _engine?.switchCamera();
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _isSpeakerOn = !_isSpeakerOn);
    await _engine?.setEnableSpeakerphone(_isSpeakerOn);
  }

  Future<void> _endCall() async {
    _durationTimer?.cancel();
    if (_isEngineReady) {
      await _engine?.leaveChannel();
    }
    if (mounted) context.pop();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _endCall();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── Remote video (full screen) ──────────────────────────────────
            _buildRemoteView(),

            // ── Connecting overlay ──────────────────────────────────────────
            if (_isConnecting && _errorMessage == null)
              _ConnectingOverlay(
                doctor: widget.doctor,
                channelId: _channelId,
              ),

            // ── Error overlay ───────────────────────────────────────────────
            if (_errorMessage != null)
              _ErrorOverlay(
                message: _errorMessage!,
                onClose: _endCall,
              ),

            // ── "Waiting for other person" hint ─────────────────────────────
            if (!_isConnecting && !_remoteJoined && _errorMessage == null)
              _WaitingHint(channelId: _channelId),

            // ── Top bar ─────────────────────────────────────────────────────
            if (!_isConnecting && _errorMessage == null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _TopCallBar(
                  doctorName: widget.doctor.name,
                  specialty: widget.doctor.specialty,
                  duration: _remoteJoined ? _formattedDuration : null,
                  channelId: _channelId,
                ),
              ),

            // ── Local PiP ───────────────────────────────────────────────────
            if (_isEngineReady && _engine != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 72,
                right: 16,
                child: _LocalPip(
                  engine: _engine!,
                  isCameraOff: _isCameraOff,
                ),
              ),

            // ── Controls ────────────────────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _CallControls(
                isMuted: _isMuted,
                isCameraOff: _isCameraOff,
                isSpeakerOn: _isSpeakerOn,
                onMute: _toggleMute,
                onCameraToggle: _toggleCamera,
                onSwitchCamera: _switchCamera,
                onSpeaker: _toggleSpeaker,
                onEndCall: _endCall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemoteView() {
    if (_remoteJoined && _remoteUid != null && _isEngineReady && _engine != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: _engine!,
          canvas: VideoCanvas(uid: _remoteUid!),
          connection: RtcConnection(channelId: _channelId),
        ),
      );
    }
    // Placeholder while waiting
    return Container(
      color: const Color(0xFF1A1A2E),
      child: Center(
        child: CircleAvatar(
          radius: 52,
          backgroundColor: AppColors.primary.withAlpha(40),
          child: Text(
            widget.doctor.initial,
            style:
                AppTypography.headlineMedium.copyWith(color: AppColors.white),
          ),
        ),
      ),
    );
  }
}

// ── Connecting overlay ─────────────────────────────────────────────────────────

class _ConnectingOverlay extends StatelessWidget {
  const _ConnectingOverlay(
      {required this.doctor, required this.channelId});
  final DoctorModel doctor;
  final String channelId;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(180),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 56,
            backgroundColor: AppColors.primary.withAlpha(40),
            child: Text(
              doctor.initial,
              style: AppTypography.headlineMedium
                  .copyWith(color: AppColors.white),
            ),
          ),
          const SizedBox(height: 20),
          Text(doctor.name,
              style: AppTypography.titleMedium
                  .copyWith(color: AppColors.white)),
          const SizedBox(height: 4),
          Text(doctor.specialty,
              style: AppTypography.bodySmall
                  .copyWith(color: Colors.white54)),
          const SizedBox(height: 32),
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          Text('Connecting to call…',
              style:
                  AppTypography.bodySmall.copyWith(color: Colors.white60)),
        ],
      ),
    );
  }
}

// ── Waiting hint with browser-join instructions ────────────────────────────────

class _WaitingHint extends StatelessWidget {
  const _WaitingHint({required this.channelId});
  final String channelId;

  static const _webDemoUrl =
      'https://webdemo.agora.io/basicVideoCall/index.html';

  void _copyChannel(BuildContext context) {
    Clipboard.setData(ClipboardData(text: channelId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Channel ID copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _copyUrl(BuildContext context) {
    Clipboard.setData(ClipboardData(text: _webDemoUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Web demo URL copied — paste in your browser'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 160,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(185),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withAlpha(25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.hourglass_top_rounded,
                    color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Text('Waiting for other person to join…',
                    style: AppTypography.labelMedium
                        .copyWith(color: Colors.white70)),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: Colors.white12),
            const SizedBox(height: 14),

            // Step 1 — channel ID
            Text('STEP 1 — Share this Channel ID',
                style: AppTypography.labelSmall
                    .copyWith(color: Colors.white38)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => _copyChannel(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(40),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.primary.withAlpha(80)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        channelId,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.primary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Icon(Icons.copy_rounded,
                        color: AppColors.primary, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Step 2 — web demo
            Text('STEP 2 — Open on any browser',
                style: AppTypography.labelSmall
                    .copyWith(color: Colors.white38)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => _copyUrl(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(12),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: Colors.white.withAlpha(25)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _webDemoUrl,
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white60,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.copy_rounded,
                        color: Colors.white38, size: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Hint text
            Text(
              'On the web page: enter your Agora App ID → paste Channel ID → click Join',
              style: AppTypography.labelSmall
                  .copyWith(color: Colors.white38, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error overlay ──────────────────────────────────────────────────────────────

class _ErrorOverlay extends StatelessWidget {
  const _ErrorOverlay({required this.message, required this.onClose});
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(200),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 56),
          const SizedBox(height: 20),
          Text(
            message,
            style: AppTypography.bodyMedium
                .copyWith(color: Colors.white70, height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          GestureDetector(
            onTap: onClose,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('Close',
                  style: AppTypography.labelMedium
                      .copyWith(color: AppColors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top call bar ───────────────────────────────────────────────────────────────

class _TopCallBar extends StatelessWidget {
  const _TopCallBar({
    required this.doctorName,
    required this.specialty,
    required this.channelId,
    this.duration,
  });
  final String doctorName;
  final String specialty;
  final String channelId;
  final String? duration;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 8, 16, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withAlpha(160), Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(doctorName,
                  style: AppTypography.titleSmall
                      .copyWith(color: AppColors.white)),
              Text(specialty,
                  style: AppTypography.bodySmall
                      .copyWith(color: Colors.white60)),
            ],
          ),
          const Spacer(),
          if (duration != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withAlpha(180),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.circle, size: 8, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(duration!,
                      style: AppTypography.labelSmall
                          .copyWith(color: AppColors.white)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Local PiP ─────────────────────────────────────────────────────────────────

class _LocalPip extends StatelessWidget {
  const _LocalPip({required this.engine, required this.isCameraOff});
  final RtcEngine engine;
  final bool isCameraOff;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 90,
        height: 130,
        child: isCameraOff
            ? Container(
                color: const Color(0xFF2A2A3E),
                child: const Icon(Icons.videocam_off_rounded,
                    color: Colors.white54, size: 28),
              )
            : AgoraVideoView(
                controller: VideoViewController(
                  rtcEngine: engine,
                  canvas: const VideoCanvas(uid: 0),
                ),
              ),
      ),
    );
  }
}

// ── Call controls ──────────────────────────────────────────────────────────────

class _CallControls extends StatelessWidget {
  const _CallControls({
    required this.isMuted,
    required this.isCameraOff,
    required this.isSpeakerOn,
    required this.onMute,
    required this.onCameraToggle,
    required this.onSwitchCamera,
    required this.onSpeaker,
    required this.onEndCall,
  });

  final bool isMuted;
  final bool isCameraOff;
  final bool isSpeakerOn;
  final VoidCallback onMute;
  final VoidCallback onCameraToggle;
  final VoidCallback onSwitchCamera;
  final VoidCallback onSpeaker;
  final VoidCallback onEndCall;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).padding.bottom + 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withAlpha(200), Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          // Secondary row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ControlBtn(
                icon: isSpeakerOn
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                label: isSpeakerOn ? 'Speaker' : 'Earpiece',
                onTap: onSpeaker,
              ),
              _ControlBtn(
                icon: Icons.flip_camera_ios_rounded,
                label: 'Flip',
                onTap: onSwitchCamera,
              ),
              _ControlBtn(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Chat',
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Primary row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ControlBtn(
                icon:
                    isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                label: isMuted ? 'Unmute' : 'Mute',
                isActive: isMuted,
                onTap: onMute,
              ),
              // End call button
              GestureDetector(
                onTap: onEndCall,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.call_end_rounded,
                      color: AppColors.white, size: 30),
                ),
              ),
              _ControlBtn(
                icon: isCameraOff
                    ? Icons.videocam_off_rounded
                    : Icons.videocam_rounded,
                label: isCameraOff ? 'Show' : 'Hide',
                isActive: isCameraOff,
                onTap: onCameraToggle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ControlBtn extends StatelessWidget {
  const _ControlBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.primary.withAlpha(200)
                  : Colors.white.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: AppTypography.labelSmall
                  .copyWith(color: Colors.white70)),
        ],
      ),
    );
  }
}
