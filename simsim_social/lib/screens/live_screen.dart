import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

const _purple = Color(0xFF8B35F5);
const _pink = Color(0xFFE52BAA);

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  // Supply these at build time. Never commit a production token to source control.
  static const _appId = String.fromEnvironment('AGORA_APP_ID');
  static const _token = String.fromEnvironment('AGORA_TOKEN');
  static const _channel = String.fromEnvironment('AGORA_CHANNEL', defaultValue: 'simsim-live-room');

  RtcEngine? _engine;
  bool _starting = false;
  bool _live = false;
  bool _muted = false;
  bool _frontCamera = true;
  bool _flash = false;
  int _filter = 0;
  String? _error;

  Future<void> _startLive() async {
    if (_appId.isEmpty) {
      setState(() => _error = 'أضف AGORA_APP_ID إلى إعدادات البناء حتى يتم الاتصال بخدمة البث.');
      return;
    }
    setState(() { _starting = true; _error = null; });
    try {
      final permissions = await [Permission.camera, Permission.microphone].request();
      if (permissions.values.any((status) => !status.isGranted)) {
        throw Exception('يجب السماح باستخدام الكاميرا والمايكروفون.');
      }
      final engine = createAgoraRtcEngine();
      await engine.initialize(const RtcEngineContext(appId: _appId));
      await engine.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
      await engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      await engine.enableVideo();
      await engine.startPreview();
      await engine.joinChannel(
        token: _token,
        channelId: _channel,
        uid: 0,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
        ),
      );
      if (!mounted) { await engine.release(); return; }
      setState(() { _engine = engine; _live = true; });
    } catch (e) {
      setState(() => _error = 'تعذر بدء البث: $e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _stopLive() async {
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      await engine.leaveChannel();
      await engine.stopPreview();
      await engine.release();
    }
    if (mounted) setState(() => _live = false);
  }

  Future<void> _switchCamera() async {
    await _engine?.switchCamera();
    if (mounted) setState(() => _frontCamera = !_frontCamera);
  }

  Future<void> _toggleFlash() async {
    final next = !_flash;
    await _engine?.setCameraTorchOn(next);
    if (mounted) setState(() => _flash = next);
  }

  Future<void> _toggleMute() async {
    final next = !_muted;
    await _engine?.muteLocalAudioStream(next);
    if (mounted) setState(() => _muted = next);
  }

  @override
  void dispose() {
    final engine = _engine;
    if (engine != null) {
      engine.leaveChannel();
      engine.stopPreview();
      engine.release();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          if (_live && _engine != null)
            AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: _engine!,
                canvas: const VideoCanvas(uid: 0),
              ),
            )
          else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF28143D), Colors.black]),
              ),
              child: Center(child: Icon(Icons.videocam_outlined, size: 92, color: Colors.white24)),
            ),
          if (_filter != 0)
            IgnorePointer(child: Container(color: _filter == 1 ? Colors.pink.withOpacity(.16) : Colors.deepPurple.withOpacity(.20))),
          SafeArea(child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
                const Spacer(),
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: _live ? Colors.red : Colors.white12, borderRadius: BorderRadius.circular(20)), child: Text(_live ? '● LIVE' : 'البث المباشر', style: const TextStyle(fontWeight: FontWeight.bold))),
              ]),
            ),
            const Spacer(),
            if (_error != null)
              Container(margin: const EdgeInsets.all(18), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(12)), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.orangeAccent))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _control(_frontCamera ? Icons.camera_front : Icons.camera_rear, 'قلب الكاميرا', _switchCamera),
                  _control(_flash ? Icons.flash_on : Icons.flash_off, 'الفلاش', _toggleFlash),
                  _control(_muted ? Icons.mic_off : Icons.mic, _muted ? 'إلغاء الكتم' : 'كتم الصوت', _toggleMute),
                ]),
                const SizedBox(height: 16),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _filterChip('طبيعي', 0), const SizedBox(width: 8),
                  _filterChip('وردي', 1), const SizedBox(width: 8),
                  _filterChip('بنفسجي', 2),
                ]),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _live ? Colors.red : _pink, padding: const EdgeInsets.symmetric(vertical: 15)),
                  onPressed: _starting ? null : (_live ? _stopLive : _startLive),
                  child: Text(_starting ? 'جارٍ الاتصال...' : (_live ? 'إنهاء البث' : 'بدء البث المباشر'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                )),
              ]),
            ),
          ])),
        ]),
      ),
    );
  }

  Widget _control(IconData icon, String label, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(40),
    child: Column(children: [Container(width: 52, height: 52, decoration: const BoxDecoration(color: Color(0xAA17121F), shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: _purple))), child: Icon(icon, color: Colors.white)), const SizedBox(height: 5), Text(label, style: const TextStyle(fontSize: 11))]),
  );

  Widget _filterChip(String label, int value) => ChoiceChip(
    label: Text(label), selected: _filter == value,
    selectedColor: _purple, backgroundColor: const Color(0xFF17121F),
    onSelected: (_) => setState(() => _filter = value),
  );
}
