import 'package:flutter/material.dart';
import '../core/revise_ai_design.dart';
import 'login_register_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SplashDelay(
      next: const LoginScreen(),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.2,
                colors: [AppColors.primaryContainer, AppColors.primary]),
          ),
          child: Stack(
            children: [
              Positioned(
                  top: -90,
                  right: -90,
                  child: _Glow(
                      size: 400,
                      color: AppColors.secondaryContainer.withOpacity(.10))),
              Positioned(
                  bottom: -90,
                  left: -80,
                  child: _Glow(
                      size: 300,
                      color: AppColors.onTertiaryContainer.withOpacity(.06))),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                            width: 168,
                            height: 168,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.secondaryContainer
                                    .withOpacity(.16),
                                boxShadow: softShadow(blur: 36))),
                        ClipRRect(
                            borderRadius: BorderRadius.circular(40),
                            child: Image.asset('assets/' + Assets.logo,
                                width: 132, height: 132, fit: BoxFit.cover)),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Text('RéviseAI Live',
                        style: h1.copyWith(color: Colors.white)),
                    const SizedBox(height: 4),
                    SizedBox(
                        width: 280,
                        child: Text(
                            'The future of interactive learning is live.',
                            textAlign: TextAlign.center,
                            style: bodyLg.copyWith(
                                color: AppColors.onPrimaryContainer))),
                  ],
                ),
              ),
              Positioned(
                bottom: 32,
                left: 0,
                right: 0,
                child: Column(children: [
                  const LoadingDots(),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.04),
                        borderRadius: BorderRadius.circular(999),
                        border:
                            Border.all(color: Colors.white.withOpacity(.06))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.security,
                          color: AppColors.secondaryFixed, size: 14),
                      const SizedBox(width: 4),
                      Text('Secure AI Environment',
                          style: caption.copyWith(
                              color: AppColors.secondaryFixed,
                              letterSpacing: 1.8))
                    ]),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [BoxShadow(color: color, blurRadius: 100)]));
}
