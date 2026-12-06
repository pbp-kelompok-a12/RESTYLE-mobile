import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../services/auth_service.dart';
import 'register_screen.dart';

class StyleQuizResult {
  final String stylePersona;
  final String preferredStyle;
  final String consciousShoppingPriority;
  final String wardrobeGoal;

  const StyleQuizResult({
    required this.stylePersona,
    required this.preferredStyle,
    required this.consciousShoppingPriority,
    required this.wardrobeGoal,
  });
}

class _QuizOption {
  final String value;
  final String label;
  final String hint;
  final IconData icon;

  const _QuizOption({
    required this.value,
    required this.label,
    required this.hint,
    required this.icon,
  });
}

class _PersonaInfo {
  final String title;
  final String description;
  final IconData icon;

  const _PersonaInfo({
    required this.title,
    required this.description,
    required this.icon,
  });
}

class StyleQuizScreen extends StatefulWidget {
  const StyleQuizScreen({
    this.isRetake = false,
    this.initialGoal,
    this.initialStyle,
    this.initialPriority,
    super.key,
  });

  /// `true` jika dibuka dari halaman Profile ("Retake"), `false` jika dari Login sebelum Register.
  final bool isRetake;
  final String? initialGoal;
  final String? initialStyle;
  final String? initialPriority;

  @override
  State<StyleQuizScreen> createState() => _StyleQuizScreenState();
}

class _StyleQuizScreenState extends State<StyleQuizScreen> {
  final AuthService _authService = AuthService();

  int _currentStep = 0; // 0, 1, 2 = pertanyaan; 3 = layar hasil persona
  String? _selectedGoal;
  String? _selectedStyle;
  String? _selectedPriority;
  bool _isSaving = false;
  Timer? _advanceTimer;

  static const _goalOptions = <_QuizOption>[
    _QuizOption(
      value: 'Organize my wardrobe',
      label: 'Organize my wardrobe',
      hint: 'Know exactly what I own',
      icon: Icons.inventory_2_outlined,
    ),
    _QuizOption(
      value: 'Discover new outfit ideas',
      label: 'Discover new outfit ideas',
      hint: 'Get more out of my clothes',
      icon: Icons.auto_awesome_outlined,
    ),
    _QuizOption(
      value: 'Buy less, shop smarter',
      label: 'Buy less, shop smarter',
      hint: 'Pause before impulse buys',
      icon: Icons.shopping_cart_outlined,
    ),
    _QuizOption(
      value: 'Refine my personal style',
      label: 'Refine my personal style',
      hint: 'Find looks that feel like me',
      icon: Icons.gps_fixed_rounded,
    ),
  ];

  static const _styleOptions = <_QuizOption>[
    _QuizOption(
      value: 'Minimal & Timeless',
      label: 'Minimal & Timeless',
      hint: 'Clean lines, neutral colors',
      icon: Icons.eco_outlined,
    ),
    _QuizOption(
      value: 'Casual & Comfy',
      label: 'Casual & Comfy',
      hint: 'Easy pieces, all day comfort',
      icon: Icons.local_cafe_outlined,
    ),
    _QuizOption(
      value: 'Thrifted & Vintage',
      label: 'Thrifted & Vintage',
      hint: 'Pre-loved finds with character',
      icon: Icons.diamond_outlined,
    ),
    _QuizOption(
      value: 'Trendy & Bold',
      label: 'Trendy & Bold',
      hint: 'Statement looks, fresh ideas',
      icon: Icons.bolt_rounded,
    ),
  ];

  static const _priorityOptions = <_QuizOption>[
    _QuizOption(
      value: 'Long-lasting quality',
      label: 'Long-lasting quality',
      hint: 'Made to be worn for years',
      icon: Icons.hourglass_bottom_rounded,
    ),
    _QuizOption(
      value: 'Easy to mix & match',
      label: 'Easy to mix & match',
      hint: 'Works with what I have',
      icon: Icons.shuffle_rounded,
    ),
    _QuizOption(
      value: 'Eco-friendly materials',
      label: 'Eco-friendly materials',
      hint: 'Lower impact fabrics',
      icon: Icons.spa_outlined,
    ),
    _QuizOption(
      value: 'Ethical & fair trade',
      label: 'Ethical & fair trade',
      hint: 'Fair for the people who make it',
      icon: Icons.handshake_outlined,
    ),
  ];

  static const _personas = <String, _PersonaInfo>{
    'Minimal & Timeless': _PersonaInfo(
      title: 'The Conscious Minimalist',
      description:
          'You prioritize versatility and functionality in your wardrobe. By maximizing mix-and-match combinations, you actively reduce textile waste and make mindful fashion choices.',
      icon: Icons.eco_rounded,
    ),
    'Casual & Comfy': _PersonaInfo(
      title: 'The Effortless Everyday',
      description:
          'Comfort and ease lead your daily outfits. You gravitate toward reliable staples you reach for again and again without chasing short-lived trends.',
      icon: Icons.local_cafe_rounded,
    ),
    'Thrifted & Vintage': _PersonaInfo(
      title: 'The Vintage Curator',
      description:
          'You see beauty in pre-loved pieces with history and character. Giving garments a second life keeps unique style alive and clothes out of landfills.',
      icon: Icons.diamond_rounded,
    ),
    'Trendy & Bold': _PersonaInfo(
      title: 'The Bold Trendsetter',
      description:
          'You love statement looks and fresh ideas. Restyling what you already own keeps your outfits exciting without the waste.',
      icon: Icons.bolt_rounded,
    ),
  };

  @override
  void initState() {
    super.initState();
    _selectedGoal = _goalOptions.any((o) => o.value == widget.initialGoal)
        ? widget.initialGoal
        : null;
    _selectedStyle = _styleOptions.any((o) => o.value == widget.initialStyle)
        ? widget.initialStyle
        : null;
    _selectedPriority =
        _priorityOptions.any((o) => o.value == widget.initialPriority)
            ? widget.initialPriority
            : null;
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  bool get _isCurrentStepAnswered {
    switch (_currentStep) {
      case 0:
        return _selectedGoal != null;
      case 1:
        return _selectedStyle != null;
      case 2:
        return _selectedPriority != null;
      default:
        return true;
    }
  }

  void _selectOption(String value) {
    setState(() {
      if (_currentStep == 0) _selectedGoal = value;
      if (_currentStep == 1) _selectedStyle = value;
      if (_currentStep == 2) _selectedPriority = value;
    });

    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 420), () {
      if (mounted && _currentStep < 3) {
        setState(() => _currentStep += 1);
      }
    });
  }

  Future<void> _finishQuiz() async {
    final styleKey = _selectedStyle ?? 'Minimal & Timeless';
    final persona = _personas[styleKey] ?? _personas['Minimal & Timeless']!;

    final result = StyleQuizResult(
      stylePersona: persona.title,
      preferredStyle: styleKey,
      consciousShoppingPriority:
          _selectedPriority ?? 'Easy to mix & match',
      wardrobeGoal: _selectedGoal ?? 'Organize my wardrobe',
    );

    if (widget.isRetake) {
      setState(() => _isSaving = true);
      try {
        await _authService.updateProfile(
          stylePersona: result.stylePersona,
          preferredStyle: result.preferredStyle,
          consciousShoppingPriority: result.consciousShoppingPriority,
          wardrobeGoal: result.wardrobeGoal,
        );
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyimpan persona: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
          ),
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterScreen(quizResult: result),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final onResult = _currentStep == 3;
    final progressValue = onResult ? 1.0 : (_currentStep / 3.0);
    final personaInfo =
        _personas[_selectedStyle ?? 'Minimal & Timeless'] ??
            _personas['Minimal & Timeless']!;

    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.whiteSolid,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: AppColors.azureMartinique,
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.azureMartinique,
                      offset: Offset(0, 7),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Quiz + Bunglon + Progress Bar
                    Row(
                      children: [
                        Image.network(
                          'https://aulia-nur51-restyle.pws.cs.ui.ac.id/static/img/bunglon_hires.png',
                          width: 56,
                          height: 56,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.eco_rounded,
                            size: 44,
                            color: AppColors.azureSanMarino,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CONSCIOUS STYLE QUIZ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppColors.azureSanMarino,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                "Let's get to know your style",
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.azureMartinique,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Close',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          onResult
                              ? 'All done!'
                              : 'Step ${_currentStep + 1} of 3',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.azureDolphin,
                          ),
                        ),
                        Text(
                          '${(progressValue * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.azureSanMarino,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progressValue,
                        minHeight: 8,
                        backgroundColor: AppColors.orangeLinen,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.azureSanMarino,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Isi Step 1 - 3 atau Layar Hasil
                    if (!onResult) ...[
                      _buildQuestionHeader(),
                      const SizedBox(height: 16),
                      ..._currentOptions.map(_buildOptionTile),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.orangeLinen,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppColors.orangePearlBrush,
                          ),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Your style persona is...',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.azureDolphin,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.yellowPeachYellow,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.azureMartinique,
                                  width: 1.4,
                                ),
                              ),
                              child: Icon(
                                personaInfo.icon,
                                size: 32,
                                color: AppColors.azureMartinique,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              personaInfo.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppColors.azureMartinique,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              personaInfo.description,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: AppColors.azureDolphin,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Navigasi Back / Next / Submit
                    Row(
                      children: [
                        if (_currentStep > 0)
                          OutlinedButton.icon(
                            onPressed: () {
                              _advanceTimer?.cancel();
                              setState(() => _currentStep -= 1);
                            },
                            icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            label: const Text('Back'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        const Spacer(),
                        if (!onResult)
                          ElevatedButton.icon(
                            onPressed: _isCurrentStepAnswered
                                ? () {
                                    _advanceTimer?.cancel();
                                    setState(() => _currentStep += 1);
                                  }
                                : null,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text('Next'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.azureSanMarino,
                              foregroundColor: AppColors.whiteSolid,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          )
                        else
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _finishQuiz,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.whiteSolid,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                            label: Text(
                              widget.isRetake
                                  ? 'Save my persona'
                                  : 'Continue to registration',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.azureSanMarino,
                              foregroundColor: AppColors.whiteSolid,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionHeader() {
    final stepNumber = '0${_currentStep + 1}';
    final questionText = switch (_currentStep) {
      0 => 'What is your main reason for joining RE:STYLE?',
      1 => 'How would you describe your everyday look?',
      _ => 'What matters most when you buy new items?',
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.yellowPeachYellow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.azureMartinique, width: 1.2),
          ),
          child: Text(
            stepNumber,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.azureMartinique,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            questionText,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.azureMartinique,
            ),
          ),
        ),
      ],
    );
  }

  List<_QuizOption> get _currentOptions {
    switch (_currentStep) {
      case 0:
        return _goalOptions;
      case 1:
        return _styleOptions;
      default:
        return _priorityOptions;
    }
  }

  String? get _currentValue {
    switch (_currentStep) {
      case 0:
        return _selectedGoal;
      case 1:
        return _selectedStyle;
      default:
        return _selectedPriority;
    }
  }

  Widget _buildOptionTile(_QuizOption option) {
    final selected = _currentValue == option.value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _selectOption(option.value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.yellowPeachYellow.withValues(alpha: 0.45)
                : AppColors.orangeLinen,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.azureMartinique
                  : AppColors.orangePearlBrush,
              width: selected ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.azureSanMarino
                      : AppColors.whiteSolid,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  option.icon,
                  size: 20,
                  color: selected
                      ? AppColors.whiteSolid
                      : AppColors.azureSanMarino,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.azureMartinique,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      option.hint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.azureDolphin,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? AppColors.azureSanMarino
                    : AppColors.azureDolphin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}