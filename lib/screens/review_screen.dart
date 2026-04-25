import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/review_service.dart';
import '../models/review_result.dart';
import 'result_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  String _statusMessage = '';
  String? _selectedFileName;
  late AnimationController _pulseController;
  late AnimationController _dotController;
  late Animation<double> _pulseAnim;

  final List<String> _loadingSteps = [
    'Extracting project files...',
    'Reading your Dart code...',
    'Analyzing code structure...',
    'Running AI review with Groq...',
    'Generating your report...',
  ];
  int _loadingStep = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat();
    _pulseAnim = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _dotController.dispose();
    super.dispose();
  }

  Future<void> _pickAndReview() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (result == null || result.files.single.path == null) return;

    final path = result.files.single.path!;
    final name = result.files.single.name;

    setState(() {
      _selectedFileName = name;
      _isLoading = true;
      _loadingStep = 0;
      _statusMessage = _loadingSteps[0];
    });

    for (int i = 1; i < _loadingSteps.length - 1; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) setState(() => _statusMessage = _loadingSteps[i]);
    }

    try {
      setState(() => _statusMessage = _loadingSteps.last);
      final reviewResult = await GroqReviewService.reviewProject(path);

      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, anim, __) => ResultScreen(result: reviewResult),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: anim,
            child: child,
          ),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }

  void _showError(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('❌', style: TextStyle(fontSize: 22)),
            SizedBox(width: 8),
            Text('Review Failed',
                style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: Text(
          message.contains('YOUR_GROQ_API_KEY')
              ? '⚠️ Please add your Groq API key!\n\nOpen:\nlib/services/review_service.dart\n\nFind:\nstatic const String _apiKey = \'YOUR_GROQ_API_KEY\';\n\nReplace with your key from console.groq.com'
              : message,
          style: const TextStyle(color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: _isLoading ? _buildLoadingState() : _buildUploadState(),
      ),
    );
  }

  Widget _buildUploadState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 16),

          // Header — centered
          Center(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C63FF), Color(0xFFFF6584)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.auto_awesome,
                      color: Colors.white, size: 32),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Master Analyzer',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Powered by Groq AI · Free',
                  style: TextStyle(
                    color: Color(0xFF4ADE80),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 36),

          // Upload card
          ScaleTransition(
            scale: _pulseAnim,
            child: GestureDetector(
              onTap: _pickAndReview,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    vertical: 44, horizontal: 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF6C63FF).withOpacity(0.15),
                      const Color(0xFFFF6584).withOpacity(0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: const Color(0xFF6C63FF).withOpacity(0.5),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.upload_file_rounded,
                        size: 54,
                        color: Color(0xFF6C63FF),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Upload Flutter Project',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Select a .zip of your Flutter project\nfor instant AI-powered review',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFF8B5CF6)],
                        ),
                        borderRadius: BorderRadius.circular(50),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6C63FF).withOpacity(0.45),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Text(
                        '📂  Select ZIP File',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 32),

          // What gets reviewed
          const Text(
            'WHAT GETS REVIEWED',
            style: TextStyle(
              color: Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              _Chip(emoji: '🎨', label: 'UI & Design'),
              _Chip(emoji: '🏗️', label: 'Code Structure'),
              _Chip(emoji: '✅', label: 'Best Practices'),
              _Chip(emoji: '⚡', label: 'Performance'),
              _Chip(emoji: '🚀', label: 'Improvements'),
            ],
          ),

          const SizedBox(height: 28),

          // Tip box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('💡', style: TextStyle(fontSize: 18)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Zip your entire Flutter project folder. The AI will read your Dart files and give you honest, specific feedback with scores.',
                    style: TextStyle(
                        color: Colors.white54, fontSize: 12, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 110,
              height: 110,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Color(0xFF6C63FF),
                  ),
                  const Icon(Icons.auto_awesome,
                      color: Color(0xFF6C63FF), size: 38),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (_selectedFileName != null)
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '📦 $_selectedFileName',
                  style:
                  const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ),
            const SizedBox(height: 20),
            Text(
              _statusMessage,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Groq AI is reviewing your project\nThis takes about 10–20 seconds',
              style: TextStyle(
                  color: Colors.white38, fontSize: 13, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            ...List.generate(_loadingSteps.length, (i) {
              final isDone = i < _loadingStep;
              final isCurrent = _statusMessage == _loadingSteps[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDone
                          ? Icons.check_circle
                          : isCurrent
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 16,
                      color: isDone
                          ? const Color(0xFF4ADE80)
                          : isCurrent
                          ? const Color(0xFF6C63FF)
                          : Colors.white24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _loadingSteps[i],
                      style: TextStyle(
                        fontSize: 12,
                        color:
                        isCurrent ? Colors.white70 : Colors.white24,
                        fontWeight: isCurrent
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String emoji;
  final String label;
  const _Chip({required this.emoji, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}