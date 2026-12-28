import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

void main() => runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '课脉',
        home: ClassPulseAppPage(),
      ),
    );

class ClassPulseAppPage extends StatefulWidget {
  const ClassPulseAppPage({super.key});

  @override
  State<ClassPulseAppPage> createState() => _ClassPulseAppPageState();
}

class _ClassPulseAppPageState extends State<ClassPulseAppPage> {
  late final WebViewController controller;
  final AudioRecorder _audioRecorder = AudioRecorder();
  final ImagePicker _imagePicker = ImagePicker();
  String? _activeAudioPath;
  DateTime? _audioStartedAt;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController();
    _initWebView();
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _replyNative(String reqId, bool ok, Object? payload) async {
    final encoded = jsonEncode(payload);
    await controller.runJavaScript(
      'window.__cpNativeResolve(${jsonEncode(reqId)}, ${ok ? 'true' : 'false'}, $encoded);',
    );
  }

  Future<void> _handleNativeMessage(String raw) async {
    String reqId = '';
    try {
      final msg = jsonDecode(raw) as Map<String, dynamic>;
      reqId = (msg['reqId'] ?? '').toString();
      final action = (msg['action'] ?? '').toString();

      switch (action) {
        case 'startAudio':
          final perm = await Permission.microphone.request();
          if (!perm.isGranted) {
            await _replyNative(reqId, false, '未授予麦克风权限，请在系统设置中开启');
            return;
          }
          final dir = await getTemporaryDirectory();
          final path = '${dir.path}/cp_rec_${DateTime.now().millisecondsSinceEpoch}.wav';
          await _audioRecorder.start(
            const RecordConfig(
              encoder: AudioEncoder.wav,
              sampleRate: 16000,
              numChannels: 1,
            ),
            path: path,
          );
          _activeAudioPath = path;
          _audioStartedAt = DateTime.now();
          await _replyNative(reqId, true, {'started': true});
          return;

        case 'pauseAudio':
          await _audioRecorder.pause();
          await _replyNative(reqId, true, {'paused': true});
          return;

        case 'resumeAudio':
          await _audioRecorder.resume();
          await _replyNative(reqId, true, {'resumed': true});
          return;

        case 'stopAudio':
          final outPath = await _audioRecorder.stop() ?? _activeAudioPath;
          _activeAudioPath = null;
          if (outPath == null || !File(outPath).existsSync()) {
            await _replyNative(reqId, true, null);
            return;
          }
          final bytes = await File(outPath).readAsBytes();
          final durS = _audioStartedAt == null
              ? 1.0
              : DateTime.now().difference(_audioStartedAt!).inMilliseconds / 1000.0;
          await _replyNative(reqId, true, {
            'base64': base64Encode(bytes),
            'mime': 'audio/wav',
            'filename': 'lecture_android.wav',
            'raw_bytes': bytes.length,
            'duration_s': durS < 1.0 ? 1.0 : durS,
          });
          return;

        case 'takePhoto':
          final camPerm = await Permission.camera.request();
          if (!camPerm.isGranted) {
            await _replyNative(reqId, false, '未授予相机权限，请在系统设置中开启');
            return;
          }
          final xfile = await _imagePicker.pickImage(
            source: ImageSource.camera,
            maxWidth: 1920,
            maxHeight: 1920,
            imageQuality: 85,
          );
          if (xfile == null) {
            await _replyNative(reqId, true, null);
            return;
          }
          final bytes = await xfile.readAsBytes();
          await _replyNative(reqId, true, {
            'base64': base64Encode(bytes),
            'mime': 'image/jpeg',
            'filename': 'board_${DateTime.now().millisecondsSinceEpoch}.jpg',
            'raw_bytes': bytes.length,
            'width': 1920,
            'height': 1080,
          });
          return;

        default:
          await _replyNative(reqId, false, '未知原生指令: $action');
      }
    } catch (e) {
      if (reqId.isNotEmpty) {
        await _replyNative(reqId, false, e.toString());
      }
    }
  }

  Future<void> _initWebView() async {
    try {
      await controller.setBackgroundColor(const Color(0xff092344));
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.addJavaScriptChannel(
        'ClassPulseNative',
        onMessageReceived: (m) => _handleNativeMessage(m.message),
      );

      final platform = controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setMediaPlaybackRequiresUserGesture(false);
        await platform.setOnPlatformPermissionRequest((request) async {
          await Permission.microphone.request();
          await Permission.camera.request();
          await request.grant();
        });
      }

      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null &&
                (uri.scheme == 'file' || uri.scheme == 'http' || uri.scheme == 'https')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() => failed = true);
            }
          },
        ),
      );
      await controller.loadFlutterAsset('assets/home.html');
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> handleBack() async {
    if (!failed) {
      final handled = await controller.runJavaScriptReturningResult('''
        (() => {
          const login = document.querySelector('#loginLayer');
          if (login) {
            if (login.inert) return true;
            if (!login.dataset.back) return false;
            login.contentWindow.postMessage('classpulse:back', '*');
            return true;
          }
          const photo = document.querySelector('.rpLightbox [data-act="photoClose"]');
          if (photo) { photo.click(); return true; }
          if (document.querySelector('.shade')) {
            document.dispatchEvent(new KeyboardEvent('keydown', {key: 'Escape'}));
            return true;
          }
          if (history.state?.depth > 0) { history.back(); return true; }
          return false;
        })()
      ''');
      if (handled == true || handled == 'true') return;
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) handleBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.light,
          systemStatusBarContrastEnforced: false,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xff092344),
          body: SafeArea(
            child: failed
                ? const Center(
                    child: Text(
                      '课脉页面加载失败，请检查安装包资源。',
                      style: TextStyle(color: Colors.white),
                    ),
                  )
                : WebViewWidget(controller: controller),
          ),
        ),
      ),
    );
  }
}
