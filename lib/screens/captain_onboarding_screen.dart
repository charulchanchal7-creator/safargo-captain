import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Rapido Captain-style 3-slide welcome onboarding carousel before Login.
class CaptainOnboardingScreen extends StatefulWidget {
  final VoidCallback onStartDriving;

  const CaptainOnboardingScreen({super.key, required this.onStartDriving});

  @override
  State<CaptainOnboardingScreen> createState() =>
      _CaptainOnboardingScreenState();
}

class _CaptainOnboardingScreenState extends State<CaptainOnboardingScreen> {
  final PageController _pageCtrl = PageController();
  int _page = 0;

  static const _slides = [
    _SlideData(
      icon: Icons.payments_rounded,
      title: 'Drive & Earn',
      subtitle: 'Up to ₹30,000/month with E-Rickshaw, Auto, Bike & Cab',
    ),
    _SlideData(
      icon: Icons.electric_rickshaw,
      title: 'Join GoTurant Captain',
      subtitle: 'Quick KYC approval & instant ride requests near you',
    ),
    _SlideData(
      icon: Icons.schedule,
      title: 'Flexible Timings & Services',
      subtitle: 'Work whenever you want — ON DUTY / OFF DUTY anytime',
    ),
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.electric_rickshaw,
                            color: AppTheme.charcoal, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'GoTurant Captain',
                          style: TextStyle(
                            color: AppTheme.charcoal,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, idx) {
                  final s = _slides[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryYellow.withAlpha(35),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppTheme.primaryYellow, width: 2),
                          ),
                          child: Icon(s.icon,
                              size: 76, color: AppTheme.primaryYellow),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 15),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => Container(
                  width: _page == i ? 22 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: _page == i ? AppTheme.primaryYellow : Colors.white30,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.onStartDriving,
                  child: const Text('Start Driving'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SlideData({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}
