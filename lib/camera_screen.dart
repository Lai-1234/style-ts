import 'dart:io';

import 'package:camera/camera.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  static Future<Uint8List?> takePhoto(BuildContext context) async {
    if (Platform.isWindows) {
      final photo = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Outfit photos',
            extensions: ['jpg', 'jpeg', 'png'],
          ),
        ],
      );
      return photo?.readAsBytes();
    }
    return Navigator.of(
      context,
    ).push<Uint8List>(MaterialPageRoute(builder: (_) => const CameraScreen()));
  }

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _index = 0;
  String? _error;
  bool _foreground = true;
  bool _opening = true;
  bool _capturing = false;
  int _request = 0;
  Future<void> _cameraWork = Future.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start(0);
  }

  // Wait for capture or disposal before opening another controller.
  void _queue(Future<void> Function() operation) {
    _cameraWork = _cameraWork
        .then((_) => operation())
        .catchError(
          (Object error, StackTrace stack) =>
              debugPrint('Camera operation failed: $error'),
        );
  }

  void _release() {
    final controller = _controller;
    _controller = null;
    if (controller != null) _queue(controller.dispose);
  }

  void _start(int index) {
    final request = ++_request;
    bool isCurrent() => mounted && _foreground && request == _request;
    _release();
    setState(() {
      _opening = true;
      _error = null;
    });
    _queue(() async {
      if (!isCurrent()) return;
      CameraController? controller;
      try {
        if (_cameras.isEmpty) {
          _cameras = await availableCameras();
          if (!isCurrent()) return;
          if (_cameras.isEmpty) {
            setState(() => _error = 'No camera found on this device.');
            return;
          }
          final back = _cameras.indexWhere(
            (camera) => camera.lensDirection == CameraLensDirection.back,
          );
          if (back >= 0) index = back;
        }
        _index = index;
        controller = CameraController(
          _cameras[index],
          ResolutionPreset.high,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        await controller.initialize();
        if (!isCurrent()) return;
        _controller = controller;
        controller = null;
      } on CameraException catch (error) {
        if (!isCurrent()) return;
        _error = error.code.startsWith('CameraAccessDenied')
            ? 'Camera permission was denied. Allow it in Settings > Apps.'
            : 'Could not open the camera. Try again.';
      } finally {
        if (isCurrent()) setState(() => _opening = false);
        await controller?.dispose();
      }
    });
  }

  void _capture() {
    final controller = _controller;
    if (controller == null || !_foreground || _capturing) return;
    setState(() => _capturing = true);
    _queue(() async {
      XFile? photo;
      try {
        if (!mounted || !_foreground) return;
        photo = await controller.takePicture();
        final bytes = await photo.readAsBytes();
        if (mounted &&
            _foreground &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context, bytes);
        }
      } catch (_) {
        if (mounted && _foreground) {
          setState(() => _error = 'Could not take the photo. Try again.');
        }
      } finally {
        if (mounted) setState(() => _capturing = false);
        if (photo != null) await File(photo.path).delete();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_foreground) {
      _foreground = true;
      _start(_index);
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        (state == AppLifecycleState.inactive && _controller != null)) {
      _foreground = false;
      _release();
      setState(() => _opening = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foreground = false;
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 14, bottom: 12),
                child: Eyebrow('Frame your whole fit', color: Colors.white70),
              ),
              Expanded(
                child: Center(
                  child: _error != null
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: () => _start(_index),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        )
                      : _opening || controller == null
                      ? const CircularProgressIndicator()
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: CameraPreview(controller),
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(
                        Icons.close,
                        size: 32,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    IconButton(
                      tooltip: 'Take photo',
                      onPressed:
                          controller == null ||
                              _error != null ||
                              _opening ||
                              _capturing
                          ? null
                          : _capture,
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(76),
                        side: const BorderSide(color: Colors.white, width: 4),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white38,
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.circle, size: 56),
                    ),
                    IconButton(
                      tooltip: 'Switch camera',
                      icon: const Icon(Icons.cameraswitch, size: 32),
                      style: IconButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white38,
                      ),
                      onPressed: _cameras.length < 2 || _opening || _capturing
                          ? null
                          : () => _start((_index + 1) % _cameras.length),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
