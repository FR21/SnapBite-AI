import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FoodRecognizerApp());
}

class AppPalette {
  static const Color background = Color(0xfff6f7f2);
  static const Color surface = Color(0xffffffff);
  static const Color primary = Color(0xff1f7a55);
  static const Color primaryDark = Color(0xff14543b);
  static const Color accent = Color(0xffffb703);
  static const Color text = Color(0xff17211c);
  static const Color muted = Color(0xff65736b);
  static const Color line = Color(0xffd9e2dc);
  static const Color danger = Color(0xffb42318);
}

class FoodRecognizerApp extends StatelessWidget {
  const FoodRecognizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Food Recognizer',
      theme: ThemeData(
        scaffoldBackgroundColor: AppPalette.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppPalette.primary,
          surface: AppPalette.surface,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: AppPalette.background,
          foregroundColor: AppPalette.text,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppPalette.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppPalette.text,
            minimumSize: const Size.fromHeight(52),
            side: const BorderSide(color: AppPalette.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        useMaterial3: true,
      ),
      home: const SplashPage(),
    );
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1400), _openHome);
  }

  void _openHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.primaryDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.restaurant_menu,
                  color: Colors.white,
                  size: 44,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Food Recognizer',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Scan food, predict instantly, and learn what is on your plate.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.76),
                      height: 1.45,
                    ),
              ),
              const Spacer(),
              const LinearProgressIndicator(
                minHeight: 5,
                color: AppPalette.accent,
                backgroundColor: Colors.white24,
              ),
              const SizedBox(height: 14),
              const Text(
                'Preparing the model...',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;
  String? _message;

  Future<void> _pick(ImageSource source) async {
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 92,
        maxWidth: 1600,
      );
      if (picked == null) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 95,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop food image',
            toolbarColor: const Color(0xff2f7d57),
            toolbarWidgetColor: Colors.white,
          ),
          IOSUiSettings(title: 'Crop food image'),
        ],
      );

      await _classifyAndOpenDetail(cropped?.path ?? picked.path);
    } on PlatformException catch (error) {
      _showMessage('Camera or gallery permission failed: ${error.message ?? error.code}');
    } catch (error) {
      _showMessage('Failed to process image: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _classifyAndOpenDetail(String imagePath) async {
    final result = await FoodClassifier().classify(imagePath);
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PredictionPage(imagePath: imagePath, result: result),
      ),
    );
  }

  void _showMessage(String message) {
    if (mounted) setState(() => _message = message);
  }

  Future<void> _openLiveCamera() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LiveCameraPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Food Recognizer',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _HomeHero(busy: _busy),
            const SizedBox(height: 18),
            Text(
              'Recognize food in seconds',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppPalette.text,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Take a photo, crop the important part, then get a prediction, recipe reference, and nutrition estimate.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppPalette.muted,
                    height: 1.45,
                  ),
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FeatureChip(icon: Icons.auto_awesome, label: 'TFLite ML'),
                _FeatureChip(icon: Icons.crop, label: 'Smart crop'),
                _FeatureChip(icon: Icons.menu_book, label: 'MealDB'),
              ],
            ),
            if (_message != null) ...[
              const SizedBox(height: 16),
              _StatusBanner(message: _message!, isError: true),
            ],
            const SizedBox(height: 24),
            _ActionTile(
              title: 'Take a photo',
              subtitle: 'Capture food directly from your device',
              icon: Icons.photo_camera,
              filled: true,
              onTap: _busy ? null : () => _pick(ImageSource.camera),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              title: 'Choose from gallery',
              subtitle: 'Use a food photo saved on your device',
              icon: Icons.photo_library,
              onTap: _busy ? null : () => _pick(ImageSource.gallery),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              title: 'Live camera feed',
              subtitle: 'Run periodic recognition from the camera',
              icon: Icons.videocam,
              onTap: _busy ? null : _openLiveCamera,
            ),
            if (_busy) ...[
              const SizedBox(height: 24),
              const _StatusBanner(
                message: 'Processing image and running the model...',
                loading: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.18,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: AppPalette.primaryDark,
          boxShadow: [
            BoxShadow(
              color: AppPalette.primaryDark.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                width: 146,
                height: 146,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppPalette.accent.withValues(alpha: 0.18),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt, color: AppPalette.accent, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'AI food scanner',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Icon(
                  busy ? Icons.hourglass_top : Icons.restaurant_menu,
                  color: Colors.white,
                  size: 82,
                ),
                const SizedBox(height: 12),
                Text(
                  busy ? 'Analysis in progress' : 'Scan. Predict. Learn.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Food model, recipes, and nutrition in one simple flow.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppPalette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppPalette.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppPalette.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : AppPalette.text;
    return Material(
      color: filled ? AppPalette.primary : AppPalette.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: filled ? AppPalette.primary : AppPalette.line,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: filled
                      ? Colors.white.withValues(alpha: 0.16)
                      : AppPalette.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: filled ? Colors.white : AppPalette.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: filled
                            ? Colors.white.withValues(alpha: 0.78)
                            : AppPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward, color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    this.isError = false,
    this.loading = false,
  });

  final String message;
  final bool isError;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppPalette.danger : AppPalette.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          if (loading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
          else
            Icon(isError ? Icons.error_outline : Icons.info_outline, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class LiveCameraPage extends StatefulWidget {
  const LiveCameraPage({super.key});

  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage> {
  CameraController? _controller;
  Timer? _timer;
  RecognitionResult? _lastResult;
  String? _lastImagePath;
  bool _initializing = true;
  bool _running = false;
  bool _inferring = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'Kamera tidak tersedia di perangkat ini.');
        return;
      }
      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) return;
      setState(() => _controller = controller);
    } catch (error) {
      if (mounted) setState(() => _error = 'Failed to open camera: $error');
    } finally {
      if (mounted) setState(() => _initializing = false);
    }
  }

  void _toggleLive() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _captureFrame());
    _captureFrame();
  }

  Future<void> _captureFrame() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _inferring) {
      return;
    }
    setState(() => _inferring = true);
    try {
      final picture = await controller.takePicture();
      final result = await FoodClassifier().classify(picture.path);
      if (!mounted) return;
      setState(() {
        _lastResult = result;
        _lastImagePath = picture.path;
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Live inference failed: $error');
    } finally {
      if (mounted) setState(() => _inferring = false);
    }
  }

  Future<void> _openDetail() async {
    final result = _lastResult;
    final imagePath = _lastImagePath;
    if (result == null || imagePath == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PredictionPage(imagePath: imagePath, result: result),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Live Camera Feed',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _initializing
            ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            : _error != null && controller == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (controller != null) CameraPreview(controller),
                            Positioned(
                              top: 18,
                              left: 18,
                              child: _LiveBadge(
                                running: _running,
                                inferring: _inferring,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: AppPalette.background,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_lastResult != null)
                              _PredictionSummary(
                                title: _lastResult!.cleanLabel,
                                subtitle:
                                    'Confidence ${_lastResult!.confidencePercent}',
                                onOpen: _openDetail,
                              )
                            else
                              const _EmptyResultHint(),
                            if (_error != null) ...[
                              const SizedBox(height: 10),
                              _StatusBanner(message: _error!, isError: true),
                            ],
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _toggleLive,
                              icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                              label: Text(_running ? 'Pause Feed' : 'Start Feed'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge({required this.running, required this.inferring});

  final bool running;
  final bool inferring;

  @override
  Widget build(BuildContext context) {
    final text = inferring ? 'Scanning' : running ? 'Live' : 'Paused';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: running ? AppPalette.accent : Colors.white54,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PredictionSummary extends StatelessWidget {
  const _PredictionSummary({
    required this.title,
    required this.subtitle,
    required this.onOpen,
  });

  final String title;
  final String subtitle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppPalette.line),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppPalette.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.restaurant, color: AppPalette.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppPalette.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: AppPalette.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Buka detail',
            onPressed: onOpen,
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
    );
  }
}

class _EmptyResultHint extends StatelessWidget {
  const _EmptyResultHint();

  @override
  Widget build(BuildContext context) {
    return const _StatusBanner(
      message: 'Press start feed to scan food from the camera.',
    );
  }
}

class PredictionPage extends StatefulWidget {
  const PredictionPage({
    super.key,
    required this.imagePath,
    required this.result,
  });

  final String imagePath;
  final RecognitionResult result;

  @override
  State<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends State<PredictionPage> {
  late final Future<MealInfo?> _mealFuture;
  late final Future<NutritionInfo?> _nutritionFuture;

  @override
  void initState() {
    super.initState();
    _mealFuture = MealDbService().search(widget.result.cleanLabel);
    _nutritionFuture = GeminiNutritionService().describe(widget.result.cleanLabel);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Prediction Result',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _PredictionHero(imagePath: widget.imagePath, result: widget.result),
            const SizedBox(height: 16),
            _InfoPanel(
              title: 'MealDB Reference',
              icon: Icons.menu_book,
              child: FutureBuilder<MealInfo?>(
                future: _mealFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const _PanelLoader();
                  }
                  final meal = snapshot.data;
                  if (meal == null) {
                    return const Text('No MealDB reference found.');
                  }
                  return MealInfoView(meal: meal);
                },
              ),
            ),
            const SizedBox(height: 14),
            _InfoPanel(
              title: 'Nutrition from Gemini',
              icon: Icons.monitor_heart,
              child: FutureBuilder<NutritionInfo?>(
                future: _nutritionFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const _PanelLoader();
                  }
                  final nutrition = snapshot.data;
                  if (nutrition == null) {
                    return const Text(
                      'Set GEMINI_API_KEY with --dart-define to load nutrition estimates.',
                    );
                  }
                  return NutritionView(nutrition: nutrition);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PredictionHero extends StatelessWidget {
  const _PredictionHero({required this.imagePath, required this.result});

  final String imagePath;
  final RecognitionResult result;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppPalette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                child: Image.file(
                  File(imagePath),
                  width: double.infinity,
                  height: 280,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.64),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified,
                        color: AppPalette.accent,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        result.confidencePercent,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.cleanLabel,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppPalette.text,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Food classifier prediction based on the selected image.',
                  style: TextStyle(color: AppPalette.muted, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppPalette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppPalette.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppPalette.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppPalette.text,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _PanelLoader extends StatelessWidget {
  const _PanelLoader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class MealInfoView extends StatelessWidget {
  const MealInfoView({super.key, required this.meal});

  final MealInfo meal;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (meal.thumbnail.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              meal.thumbnail,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
            ),
          ),
        const SizedBox(height: 12),
        Text(
          meal.name,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppPalette.text,
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 12),
        Text('Ingredients', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: meal.ingredients
              .map(
                (item) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppPalette.line),
                  ),
                  child: Text(
                    '${item.measure} ${item.name}'.trim(),
                    style: const TextStyle(
                      color: AppPalette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        Text('Instructions', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Text(
          meal.instructions,
          style: const TextStyle(color: AppPalette.muted, height: 1.45),
        ),
      ],
    );
  }
}

class NutritionView extends StatelessWidget {
  const NutritionView({super.key, required this.nutrition});

  final NutritionInfo nutrition;

  @override
  Widget build(BuildContext context) {
    final rows = [
      _NutritionMetric('Calories', nutrition.calories, Icons.local_fire_department),
      _NutritionMetric('Carbs', nutrition.carbohydrates, Icons.grain),
      _NutritionMetric('Fat', nutrition.fat, Icons.opacity),
      _NutritionMetric('Fiber', nutrition.fiber, Icons.eco),
      _NutritionMetric('Protein', nutrition.protein, Icons.fitness_center),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rows.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 96,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) => rows[index],
    );
  }
}

class _NutritionMetric extends StatelessWidget {
  const _NutritionMetric(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppPalette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppPalette.primary, size: 20),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppPalette.text,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppPalette.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class FoodClassifier {
  static const String modelAsset = 'assets/models/food_classification.tflite';
  static const String labelAsset = 'assets/models/labels.txt';

  Future<RecognitionResult> classify(String imagePath) async {
    final modelBytes = await rootBundle.load(modelAsset).catchError((_) {
      throw StateError(
        'Model not found. Download the Kaggle model and place it at $modelAsset.',
      );
    });
    final labelText = await rootBundle.loadString(labelAsset);
    final labels = labelText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return Isolate.run(
      () => _runInference(
        InferenceInput(
          imagePath: imagePath,
          modelData: modelBytes.buffer.asUint8List(),
          labels: labels,
        ),
      ),
    );
  }
}

class InferenceInput {
  const InferenceInput({
    required this.imagePath,
    required this.modelData,
    required this.labels,
  });

  final String imagePath;
  final Uint8List modelData;
  final List<String> labels;
}

RecognitionResult _runInference(InferenceInput input) {
  final interpreter = Interpreter.fromBuffer(input.modelData);
  try {
    final inputTensor = interpreter.getInputTensor(0);
    final outputTensor = interpreter.getOutputTensor(0);
    final inputShape = inputTensor.shape;
    final outputShape = outputTensor.shape;
    final imageSize = inputShape.length >= 3 ? inputShape[1] : 224;
    final channels = inputShape.length >= 4 ? inputShape[3] : 3;
    final outputSize = outputShape.isEmpty ? input.labels.length : outputShape.last;

    final decoded = img.decodeImage(File(input.imagePath).readAsBytesSync());
    if (decoded == null) {
      throw StateError('The image is invalid or corrupted.');
    }

    final resized = img.copyResizeCropSquare(decoded, size: imageSize);
    final modelInput = _buildModelInput(resized, imageSize, channels, inputTensor.type);
    final isFloatOutput = outputTensor.type == TensorType.float32;
    final output = isFloatOutput
        ? [List<double>.filled(outputSize, 0)]
        : [List<int>.filled(outputSize, 0)];
    interpreter.run(modelInput, output);

    final scores = output.first
        .map(
          (value) => isFloatOutput
              ? (value as double)
              : ((value as int) - outputTensor.params.zeroPoint) *
                  outputTensor.params.scale,
        )
        .toList();
    var bestIndex = 0;
    var bestScore = scores.isEmpty ? 0.0 : scores.first;
    for (var index = 1; index < scores.length; index++) {
      if (scores[index] > bestScore) {
        bestIndex = index;
        bestScore = scores[index];
      }
    }

    final label = bestIndex < input.labels.length ? input.labels[bestIndex] : 'unknown';
    final confidence = bestScore <= 1 ? bestScore : bestScore / 100;
    return RecognitionResult(
      label: label,
      confidence: confidence.clamp(0, 1).toDouble(),
    );
  } finally {
    interpreter.close();
  }
}

Object _buildModelInput(
  img.Image image,
  int size,
  int channels,
  TensorType type,
) {
  final isFloat = type == TensorType.float32;
  return List.generate(
    1,
    (_) => List.generate(
      size,
      (y) => List.generate(
        size,
        (x) {
          final pixel = image.getPixel(x, y);
          final rgb = [pixel.r, pixel.g, pixel.b];
          final values = rgb.take(math.max(1, channels));
          return isFloat
              ? values.map((value) => value / 255.0).toList()
              : values.map((value) => value.round()).toList();
        },
      ),
    ),
  );
}

class RecognitionResult {
  const RecognitionResult({required this.label, required this.confidence});

  final String label;
  final double confidence;

  String get cleanLabel => label.replaceAll('_', ' ');

  String get confidencePercent => '${(confidence * 100).toStringAsFixed(2)}%';
}

class MealDbService {
  Future<MealInfo?> search(String query) async {
    for (final candidate in _mealSearchCandidates(query)) {
      final uri = Uri.https('www.themealdb.com', '/api/json/v1/1/search.php', {
        's': candidate,
      });
      final response = await http.get(uri);
      if (response.statusCode != 200) continue;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final meals = data['meals'];
      if (meals is List && meals.isNotEmpty) {
        return MealInfo.fromJson(meals.first as Map<String, dynamic>);
      }
    }
    return null;
  }

  List<String> _mealSearchCandidates(String query) {
    final normalized = query
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    final words = normalized
        .split(' ')
        .where((word) => word.length > 3)
        .where((word) => !{'style', 'with', 'and', 'food'}.contains(word))
        .toList();
    return <String>[
      normalized,
      if (words.length > 1) words.join(' '),
      ...words.reversed,
    ].where((item) => item.isNotEmpty).toSet().toList();
  }
}

class MealInfo {
  const MealInfo({
    required this.name,
    required this.thumbnail,
    required this.instructions,
    required this.ingredients,
  });

  final String name;
  final String thumbnail;
  final String instructions;
  final List<MealIngredient> ingredients;

  factory MealInfo.fromJson(Map<String, dynamic> json) {
    final ingredients = <MealIngredient>[];
    for (var index = 1; index <= 20; index++) {
      final name = (json['strIngredient$index'] ?? '').toString().trim();
      final measure = (json['strMeasure$index'] ?? '').toString().trim();
      if (name.isNotEmpty) {
        ingredients.add(MealIngredient(name: name, measure: measure));
      }
    }

    return MealInfo(
      name: (json['strMeal'] ?? '').toString(),
      thumbnail: (json['strMealThumb'] ?? '').toString(),
      instructions: (json['strInstructions'] ?? '').toString(),
      ingredients: ingredients,
    );
  }
}

class MealIngredient {
  const MealIngredient({required this.name, required this.measure});

  final String name;
  final String measure;
}

class GeminiNutritionService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  Future<NutritionInfo?> describe(String foodName) async {
    if (_apiKey.isEmpty) return null;

    final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _apiKey);
    final prompt = '''
Provide estimated nutrition for one serving of $foodName as valid JSON only.
Use these keys: calories, carbohydrates, fat, fiber, protein.
Each value must be a short string with units.
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.isEmpty) return null;

    final jsonText = text.replaceAll('```json', '').replaceAll('```', '').trim();
    final data = jsonDecode(jsonText) as Map<String, dynamic>;
    return NutritionInfo(
      calories: (data['calories'] ?? '-').toString(),
      carbohydrates: (data['carbohydrates'] ?? '-').toString(),
      fat: (data['fat'] ?? '-').toString(),
      fiber: (data['fiber'] ?? '-').toString(),
      protein: (data['protein'] ?? '-').toString(),
    );
  }
}

class NutritionInfo {
  const NutritionInfo({
    required this.calories,
    required this.carbohydrates,
    required this.fat,
    required this.fiber,
    required this.protein,
  });

  final String calories;
  final String carbohydrates;
  final String fat;
  final String fiber;
  final String protein;
}

