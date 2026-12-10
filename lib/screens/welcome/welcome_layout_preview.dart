import 'package:material_ui/material_ui.dart';

import '../auth/auth.dart';
import '../../ui/forest_scene_painter.dart';

class WelcomeLayoutPreview extends StatefulWidget {
  const WelcomeLayoutPreview({super.key});

  @override
  State<WelcomeLayoutPreview> createState() => _WelcomeLayoutPreviewState();
}

class _WelcomeLayoutPreviewState extends State<WelcomeLayoutPreview> {
  final PageController _controller = PageController();
  int _page = 0;

  static const Color background = Color(0xFF121A16);
  static const Color card = Color(0xFF1C2822);
  static const Color nested = Color(0xFF26362F);
  static const Color ink = Color(0xFFEDF3EF);
  static const Color subtle = Color(0xFF9FB1A7);
  static const Color accent = Color(0xFF5DBB96);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == 0) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
      return;
    }

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AuthScreen(signUp: true),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 12),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (value) {
                    setState(() => _page = value);
                  },
                  children: const [
                    _WelcomeSlide(
                      eyebrow: 'A CALMER WAY TO MOVE FORWARD',
                      title: 'Find your rhythm.',
                      subtitle:
                          'Bring your tasks, focus time, and daily routines '
                          'into a rhythm that feels right for you.',
                      scene: 0,
                    ),
                    _WelcomeSlide(
                      eyebrow: 'SMALL STEPS. MEANINGFUL GROWTH.',
                      title: 'Make room to bloom.',
                      subtitle:
                          'Build healthier habits, celebrate your progress, '
                          'and make space for the life beyond studying.',
                      scene: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildPageIndicator(),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: background,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _page == 0 ? 'Continue' : 'Get Started',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .2,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Icon(
                        _page == 0
                            ? Icons.arrow_forward_rounded
                            : Icons.spa_rounded,
                        size: 19,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _page == 0
                    ? 'A little progress, at your own pace.'
                    : 'Your journey starts with one small step.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: subtle,
                  fontSize: 11,
                  letterSpacing: .25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: nested,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: accent.withValues(alpha: .18),
            ),
          ),
          child: const Icon(
            Icons.eco_rounded,
            color: accent,
            size: 21,
          ),
        ),
        const SizedBox(width: 11),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SYNCPACE',
              style: TextStyle(
                color: ink,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.5,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'STUDY SMART. LIVE BALANCED.',
              style: TextStyle(
                color: subtle,
                fontSize: 8,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.15,
              ),
            ),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withValues(alpha: .06),
            ),
          ),
          child: Text(
            '0${_page + 1} / 02',
            style: const TextStyle(
              color: subtle,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (index) {
        final selected = _page == index;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: selected ? 27 : 7,
          height: 7,
          decoration: BoxDecoration(
            color: selected ? accent : const Color(0xFF405047),
            borderRadius: BorderRadius.circular(20),
          ),
        );
      }),
    );
  }
}

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.scene,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final int scene;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 6,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: CustomPaint(
              painter: ForestScenePainter(scene: scene),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(height: 27),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  eyebrow,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _WelcomeLayoutPreviewState.accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.7,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _WelcomeLayoutPreviewState.ink,
                    fontSize: 29,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.8,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _WelcomeLayoutPreviewState.subtle,
                    fontSize: 13,
                    height: 1.55,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
