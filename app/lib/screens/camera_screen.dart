import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../utils/haptics.dart';
import '../widgets/common.dart';
import 'processing_screen.dart';

/// 2. Snap your outfit — live camera with a body outline and a self-timer,
/// so you can put the phone down, step back and get your whole outfit in.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _noCamera = false;
  int? _countdown; // 3..1 while the self-timer runs
  Timer? _timer;
  bool _taking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    try {
      _cameras = await availableCameras();
    } catch (_) {
      _cameras = [];
    }
    if (_cameras.isEmpty) {
      setState(() => _noCamera = true);
      return;
    }
    final back = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
    _cameraIndex = back >= 0 ? back : 0;
    await _startCamera();
  }

  Future<void> _startCamera() async {
    final old = _controller;
    final controller = CameraController(_cameras[_cameraIndex], ResolutionPreset.high, enableAudio: false);
    _controller = controller;
    await old?.dispose();
    try {
      await controller.initialize();
    } catch (_) {
      if (mounted) setState(() => _noCamera = true);
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      c.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _flip() {
    if (_cameras.length < 2) return;
    Haptics.tick();
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    _startCamera();
  }

  void _startTimer() {
    Haptics.tick();
    setState(() => _countdown = 5);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final next = (_countdown ?? 1) - 1;
      if (next <= 0) {
        t.cancel();
        setState(() => _countdown = null);
        _takePhoto();
      } else {
        Haptics.tick();
        setState(() => _countdown = next);
      }
    });
  }

  Future<void> _takePhoto() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _taking) return;
    setState(() => _taking = true);
    try {
      final file = await c.takePicture();
      await Haptics.bump();
      _goProcess(file.path);
    } catch (_) {
      if (mounted) showMessage(context, "Couldn't take the photo, try again.");
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Future<void> _pickFromGallery() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxHeight: 2000);
    if (file != null) _goProcess(file.path);
  }

  void _goProcess(String path) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ProcessingScreen(photoPath: path)));
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, color: AppColors.cream),
                tooltip: 'Back',
              ),
              const Expanded(
                child: Text('Snap your outfit',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.cream, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                onPressed: _cameras.length > 1 ? _flip : null,
                icon: const Icon(Icons.cameraswitch_outlined, color: AppColors.cream),
                tooltip: 'Switch camera',
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(fit: StackFit.expand, children: [
                  if (c != null && ready)
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: c.value.previewSize?.height ?? 1080,
                        height: c.value.previewSize?.width ?? 1920,
                        child: CameraPreview(c),
                      ),
                    )
                  else
                    Container(
                      color: const Color(0xFF3A302D),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _noCamera ? 'No camera found. Pick a full-body photo from your gallery.' : 'Starting camera…',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.cream, fontSize: 16),
                      ),
                    ),
                  CustomPaint(painter: _BodyOutlinePainter(active: _countdown != null)),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 16,
                    child: Center(
                      child: Pill(
                        _countdown != null ? 'Hold still… strike a pose!' : 'Full body inside the outline',
                        color: _countdown != null ? AppColors.mint : AppColors.white,
                      ),
                    ),
                  ),
                  if (_countdown != null)
                    Center(
                      child: Text('$_countdown',
                              style: const TextStyle(
                                  fontSize: 120, fontWeight: FontWeight.w900, color: AppColors.butter))
                          .animate(key: ValueKey(_countdown))
                          .scale(begin: const Offset(1.6, 1.6), duration: 400.ms, curve: Curves.easeOutBack)
                          .fadeIn(duration: 200.ms),
                    ),
                ]),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text('Your face is removed before anything is saved.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.cream, fontSize: 13)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _RoundButton(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: _pickFromGallery),
              GestureDetector(
                onTap: ready && _countdown == null ? _takePhoto : null,
                child: Container(
                  width: 82,
                  height: 82,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, border: Border.all(color: AppColors.cream, width: 4)),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _taking ? AppColors.muted : AppColors.bubblegum,
                    ),
                  ),
                ),
              ),
              _RoundButton(
                icon: Icons.timer_outlined,
                label: '5s timer',
                onTap: ready && _countdown == null ? _startTimer : null,
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: onTap == null ? AppColors.muted : AppColors.cream, size: 30),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: AppColors.cream, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

/// Dashed body outline (turns solid mint while the timer runs).
class _BodyOutlinePainter extends CustomPainter {
  _BodyOutlinePainter({required this.active});
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cx = w / 2;
    final unit = h / 9; // body ~ 8 "heads" tall
    final paint = Paint()
      ..color = active ? AppColors.mint : const Color(0xE6FFF8F3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 5 : 3;

    final path = Path()
      ..addOval(Rect.fromCenter(center: Offset(cx, unit * 1.1), width: unit * 0.8, height: unit))
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - unit * 0.9, unit * 1.8, unit * 1.8, unit * 3), Radius.circular(unit * 0.4)))
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - unit * 0.75, unit * 4.7, unit * 0.65, unit * 3.6), Radius.circular(unit * 0.3)))
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + unit * 0.1, unit * 4.7, unit * 0.65, unit * 3.6), Radius.circular(unit * 0.3)));

    if (active) {
      canvas.drawPath(path, paint);
      return;
    }
    // dashed
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 14), paint);
        d += 24;
      }
    }
  }

  @override
  bool shouldRepaint(_BodyOutlinePainter old) => old.active != active;
}
