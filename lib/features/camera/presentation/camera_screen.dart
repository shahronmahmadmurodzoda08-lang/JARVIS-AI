import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  String? _error;
  bool _initializing = true;
  bool _capturing = false;
  int _selectedCamera = 0;
  FlashMode _flashMode = FlashMode.off;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeController();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _disposeController();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _disposeController() async {
    final old = _controller;
    _controller = null;
    if (old != null) await old.dispose();
  }

  Future<void> _initializeCamera() async {
    if (!mounted) return;
    setState(() {
      _initializing = true;
      _error = null;
    });
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw Exception('Камера дар ин дастгоҳ ёфт нашуд.');
      _selectedCamera = _selectedCamera.clamp(0, _cameras.length - 1);
      final next = CameraController(
        _cameras[_selectedCamera],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await next.initialize();
      await next.setFlashMode(_flashMode);
      if (!mounted) {
        await next.dispose();
        return;
      }
      final old = _controller;
      _controller = next;
      await old?.dispose();
      setState(() => _initializing = false);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = switch (e.code) {
          'CameraAccessDenied' => 'Иҷозати камера дода нашудааст.',
          'CameraAccessDeniedWithoutPrompt' => 'Иҷозати камераро аз танзимоти телефон фаъол кунед.',
          'CameraAccessRestricted' => 'Дастрасӣ ба камера маҳдуд аст.',
          _ => 'Хатои камера: ${e.description ?? e.code}',
        };
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _initializing) return;
    _selectedCamera = (_selectedCamera + 1) % _cameras.length;
    await _disposeController();
    await _initializeCamera();
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final modes = await controller.getFlashMode();
    final next = modes == FlashMode.off ? FlashMode.torch : FlashMode.off;
    try {
      await controller.setFlashMode(next);
      if (mounted) setState(() => _flashMode = next);
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Флеш дастрас нест: ${e.description ?? e.code}')),
      );
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) return;
    setState(() => _capturing = true);
    try {
      final image = await controller.takePicture();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Акс гирифта шуд'),
          content: Text('Файл: ${image.name}\nҶойгиршавӣ: ${image.path}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Хуб')),
          ],
        ),
      );
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Акс гирифта нашуд: ${e.description ?? e.code}')),
      );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('JARVIS CAMERA'),
        actions: [
          IconButton(
            tooltip: _flashMode == FlashMode.off ? 'Флеш фаъол' : 'Флеш хомӯш',
            onPressed: _toggleFlash,
            icon: Icon(_flashMode == FlashMode.off ? Icons.flash_off : Icons.flash_on),
          ),
          IconButton(
            tooltip: 'Гузариш байни камераҳо',
            onPressed: _switchCamera,
            icon: const Icon(Icons.cameraswitch),
          ),
        ],
      ),
      body: ColoredBox(
        color: Colors.black,
        child: Center(
          child: _initializing
              ? const CircularProgressIndicator()
              : _error != null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.no_photography, color: Colors.white70, size: 56),
                          const SizedBox(height: 16),
                          Text(_error!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _initializeCamera,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Аз нав кӯшиш кардан'),
                          ),
                        ],
                      ),
                    )
                  : controller != null && controller.value.isInitialized
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            CameraPreview(controller),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 28),
                                child: FloatingActionButton.large(
                                  onPressed: _capturing ? null : _capture,
                                  child: _capturing
                                      ? const CircularProgressIndicator()
                                      : const Icon(Icons.camera_alt, size: 34),
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Text('Камера дастрас нест', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}
