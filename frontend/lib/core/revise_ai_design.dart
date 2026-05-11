import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

export 'package:flutter/material.dart';

class AppColors {
  static const onPrimary = Color(0xffffffff);
  static const onSecondaryContainer = Color(0xff00566a);
  static const background = Color(0xfff8f9ff);
  static const surface = Color(0xfff8f9ff);
  static const surfaceContainerLow = Color(0xffeff4ff);
  static const surfaceContainer = Color(0xffe5eeff);
  static const surfaceContainerHigh = Color(0xffdce9ff);
  static const surfaceContainerHighest = Color(0xffd3e4fe);
  static const primary = Color(0xff003034);
  static const primaryContainer = Color(0xff14474c);
  static const primaryFixed = Color(0xffbbebf1);
  static const onPrimaryContainer = Color(0xff85b4ba);
  static const secondary = Color(0xff00677f);
  static const secondaryContainer = Color(0xff00d2ff);
  static const secondaryFixed = Color(0xffb6ebff);
  static const onSurface = Color(0xff0b1c30);
  static const onSurfaceVariant = Color(0xff404849);
  static const outline = Color(0xff707979);
  static const outlineVariant = Color(0xffc0c8c9);
  static const error = Color(0xffba1a1a);
  static const errorContainer = Color(0xffffdad6);
  static const onTertiaryContainer = Color(0xff00c1b2);
  static const tertiaryContainer = Color(0xff004943);
}

class Assets {
  static const logo = 'r_viseai_live_logo.png';
  static const loginHero =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuB6lSRPuA6UHbp3VECnw3nc8jbSQl3vKPfHjgHXmfveU8u5WheOZE-4He4sfNBDVG_WIkSRzEC72--gNRJJqWBDmlTNmlqgdCqHvTw5xsQj9xe3YhryCxP92jyJBS-UvvYDjP2sONx0vwnUVytGZFRiDYr0R9pupxebC0LCZwW8zs7V1yZLRLD1Vr7KI_TW7WDBQUEwS80xbEdstLrGAb23mxKNALRo67k4wrif34wsyJVfKQsAgXe42auJ5VaHbZU68NZMsvY5nOY';
  static const profile =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDt7f03ZaSyrNBknS1WvsNr-ARTBX0tZ9wE3oMzcjLicAkFSmcVF5tyg2-JQgubnlk0uXkpVNMWMSX7O2h8dsz60LzW1ikFyOH1WHeBAdkyWYtnvnqJPWDU1qzhOVQ7j2Bl_wam0i6w6J3svYIuxDNkJ1rQCj8qZsMTwBG71qo3fA2z2_0DuZoEFGfXXYD4Nkyfw2yQi1qc6322BM6DRDpl33wbn7UL67v0Xk58wNbmHBtz2Anag81S_CQH-M5-n4TgLHsaY3Y6cro';
  static const quantum =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuAUS49m4uifqrZBM2Mil-qaRrzl1ImDDXbEA9vnAuUaXH1tUScewnW4wdJOOoQzh5fz0Nvr309jVyqa09DwfMJUBrnz9lJAB5r4dxBBzgAq6utSabYDyzgajj1chirX62wtE3AXkRFlxPqtLrGHBTpWZf_7cKM6LmBJkbnkMoCMPISKPNI10U-FYveoWhDWOH2mFEt0tMsz8ButVHevZjv3AyK2aAO7cCthg_syqsVLSc8zxup_ywvxMBMlyADBtweHkpRLilph1as';
  static const biology =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBpzli13PAg38kDTLbBaWnSs_04-zLqRNlf7SSEsJPUR4K20rb4I6ops__qA2Y-hyZSeWdIye0b71hvbAf6AA1MBY94Z8GsN_7_di9IbaxpBGxPspzKc2mPkeWA4rcNsXTV7kHvOLNvHZ2BTqT_cxXTCYpmFiYIpFMVzu1q2BNfIdjGa0cHxD8h14lA2VMxDI6ggU1fThyI3dlDTq5pe5hL4G89VzbwxlJ-iNjC7ozGkodxaPpB35moH7gpbfQ313WEeM3tu4ul40k';
  static const neural =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCqbBhaBks6fnMR4eLqDW_7z45GObZGrv6W0yRFtmpnivRMLD-x8xk77g7WXBMjPZxn0c-Uqcrk82fHU6xcNDvDvEYdkoDt_6rIqul3I25LrwnHeSndIwWgMuGu_Az1A3IWuZGXKWAW6VvnzaoP8izacqCG0Lr7CAUMUq1589cVo3_dGt8GlM2LGp-1TPKzRKNB1t-JzxcUN7qquOU6KkkItiKVESWD4U8laiZHyBmB4U9fdJaKcgkvn7J57cQAWH_0wElDHQOSUjE';
  static const cell =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBc_iDCis_l-o4mhruXUhl4Y2_pyffTAOwNyTuskTC9TQLRMNFuBq4rzK3IGbZFI_K4rA-KWtVrTmCkzgmDICGQXlrfXjak20qJjqdUgDdbd5S0W1duoxCm6ZEvPmrv0agqYaDNZwt4XasAoyqLmgEgCpv_CqqybUd8RU4rPCHvHtWAppv9vYpef2wwMnKkLlo5UvI1dbz7iRICqW5zf0Elj0H1qQU-vpHJF0do-PHGm0o7e70vQRz7nSqMhyCt2oM-cv8G95AgOiI';
  static const tutor =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCP27L6byX57sOD72G960v-JjwSsV-0HQMVE-Y_Wb_A1hhpTDcR9XUgiiKZyima1E93_rAm0TJxib1KBwArtfJcJFUusC-4Xkj8Gp0aM2UwbAjSpbzenGwUxL6a6S7uIjW04akDzINapoOZ8ot2nn97Xu4fnmEizQ1nesHCp75jjyfcbbVX1g0eJ4rm_zhlwmCd0lP96ZPj6cDdcW7L6Hw7lO5PRv3aDBXJkb-qZ_1t3AnU51cbtJJWpdnOpGnBhmnq7T1q2katM0c';
  static const bastille =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCIGV-wncBTvOTu-OJdsqrFXzD1kwRc0i7I6NlZ6nj34dgpBH94Z0yjoP6b3HuwL1ECvrnnMlpp7MFoguAys60CRAmwkuRNZqUNFigG8yjwt43QHS5SEc5fDfO27p-0L8UdUVv87kwD1FQl36HDDAcT1vDgtDoabrvyTQ41Cu6RPPCEpiAOzJZK84cH7XDKfHrI1cmW-hJNWuYI7KiIm-YNKHfKSRL5SfLSihyqdk62RuIyHSAPCOW9zzGp9wU7hjVsdd8AapTNF8M';
}

TextStyle get h1 => const TextStyle(
    fontFamily: 'Lexend',
    fontSize: 32,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppColors.onSurface);
TextStyle get h2 => const TextStyle(
    fontFamily: 'Lexend',
    fontSize: 24,
    height: 1.33,
    fontWeight: FontWeight.w600,
    color: AppColors.onSurface);
TextStyle get h3 => const TextStyle(
    fontFamily: 'Lexend',
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.onSurface);
TextStyle get bodyLg => const TextStyle(fontSize: 18, height: 1.55);
TextStyle get bodyMd => const TextStyle(fontSize: 16, height: 1.5);
TextStyle get labelMd =>
    const TextStyle(fontSize: 14, height: 1.42, fontWeight: FontWeight.w600);
TextStyle get caption =>
    const TextStyle(fontSize: 12, height: 1.33, fontWeight: FontWeight.w500);

enum AppTab { home, library, live, tutor, profile }

class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute({required Widget child})
      : super(
          pageBuilder: (_, __, ___) => child,
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        );
}

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.active,
    this.appBar,
    this.floatingActionButton,
    this.bottomBar,
    this.showBottomNav = true,
  });

  final Widget child;
  final AppTab active;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomBar;
  final bool showBottomNav;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBar ?? const AppTopBar(showAvatar: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 768),
          child: child,
        ),
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar:
          bottomBar ?? (showBottomNav ? AppBottomBar(active: active) : null),
    );
  }
}

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.title = 'ReviseAI Live',
    this.subtitle,
    this.showAvatar = false,
    this.avatarUrl = Assets.profile,
    this.showLanguage = false,
    this.showBack = false,
    this.showClose = false,
    this.showSearch = false,
    this.onBack,
    this.actions,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final bool showAvatar;
  final String avatarUrl;
  final bool showLanguage;
  final bool showBack;
  final bool showClose;
  final bool showSearch;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return BrandAppBar(
      title: title,
      subtitle: subtitle,
      showAvatar: showAvatar,
      avatarUrl: avatarUrl,
      showLanguage: showLanguage,
      showBack: showBack,
      showClose: showClose,
      showSearch: showSearch,
      onBack: onBack,
      actions: actions,
      bottom: bottom,
    );
  }
}

class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandAppBar({
    super.key,
    this.title = 'RéviseAI Live',
    this.subtitle,
    this.showAvatar = false,
    this.avatarUrl = Assets.profile,
    this.showLanguage = false,
    this.showBack = false,
    this.showClose = false,
    this.showSearch = false,
    this.onBack,
    this.actions,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final bool showAvatar;
  final String avatarUrl;
  final bool showLanguage;
  final bool showBack;
  final bool showClose;
  final bool showSearch;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      surfaceTintColor: Colors.transparent,
      backgroundColor: Colors.white.withOpacity(.9),
      elevation: 0,
      leadingWidth: showAvatar ? 72 : null,
      leading: _leading(context),
      centerTitle: true,
      title: subtitle == null
          ? GradientText(title, style: h3.copyWith(fontSize: 20))
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GradientText(title, style: h3.copyWith(fontSize: 18)),
                const SizedBox(height: 2),
                Text(
                  subtitle!.toUpperCase(),
                  style: caption.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
      actions: actions ?? _defaultActions(),
      bottom: bottom,
    );
  }

  Widget? _leading(BuildContext context) {
    if (showBack || showClose) {
      return IconButton(
        onPressed: onBack ?? () => Navigator.maybePop(context),
        icon: Icon(
          showClose ? Icons.close : Icons.arrow_back,
          color: AppColors.primary,
        ),
      );
    }
    if (showAvatar) {
      return Padding(
        padding: const EdgeInsets.only(left: 20),
        child: CircleAvatar(backgroundImage: NetworkImage(avatarUrl)),
      );
    }
    return null;
  }

  List<Widget> _defaultActions() {
    return [
      if (showLanguage)
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.language, color: AppColors.secondary),
        ),
      if (showSearch)
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.search, color: AppColors.onSurfaceVariant),
        ),
      if (showAvatar || showSearch)
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications, color: AppColors.secondary),
        ),
      const SizedBox(width: 8),
    ];
  }
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key, required this.active});

  final AppTab active;

  @override
  Widget build(BuildContext context) {
    return BottomNav(active: active);
  }
}

class AppBottomActionBar extends StatelessWidget {
  const AppBottomActionBar({
    super.key,
    required this.leading,
    required this.action,
  });

  final Widget leading;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 88,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.86),
            border: const Border(top: BorderSide(color: Color(0xffeef2f7))),
          ),
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 768),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [leading, action],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.active});

  final AppTab active;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(.82),
              border: const Border(top: BorderSide(color: Color(0xffeef2f7)))),
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                NavItem(
                    tab: AppTab.home,
                    icon: Icons.home,
                    label: 'Home',
                    route: '/dashboard'),
                NavItem(
                    tab: AppTab.library,
                    icon: Icons.menu_book,
                    label: 'Library',
                    route: '/library'),
                NavItem(
                    tab: AppTab.live,
                    icon: Icons.sensors,
                    label: 'Live',
                    route: '/join-quiz'),
                NavItem(
                    tab: AppTab.tutor,
                    icon: Icons.smart_toy,
                    label: 'Tutor',
                    route: '/ai-chat-tutor'),
                NavItem(
                    tab: AppTab.profile,
                    icon: Icons.person,
                    label: 'Profile',
                    route: '/profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NavItem extends StatelessWidget {
  const NavItem(
      {super.key,
      required this.tab,
      required this.icon,
      required this.label,
      required this.route});

  final AppTab tab;
  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    final selected =
        context.findAncestorWidgetOfExactType<BottomNav>()?.active == tab;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: selected
          ? null
          : () => Navigator.of(context).pushReplacementNamed(route),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: selected
                ? const Color(0xffecfdf5).withOpacity(.65)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                color:
                    selected ? Colors.teal.shade600 : Colors.blueGrey.shade300),
            Text(label,
                style: const TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 10,
                        fontWeight: FontWeight.w500)
                    .copyWith(
                        color: selected
                            ? Colors.teal.shade600
                            : Colors.blueGrey.shade300)),
          ],
        ),
      ),
    );
  }
}

class NetworkImageBox extends StatelessWidget {
  const NetworkImageBox(this.url,
      {super.key, this.width, this.height, this.fit = BoxFit.cover});

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          color: AppColors.surfaceContainer,
          child: const Icon(Icons.image, color: AppColors.secondary)),
    );
  }
}

class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) =>
          const LinearGradient(colors: [Color(0xff0d9488), Color(0xff3b82f6)])
              .createShader(bounds),
      child: Text(text, style: style.copyWith(color: Colors.white)),
    );
  }
}

List<BoxShadow> softShadow({double blur = 12}) => [
      BoxShadow(
          color: AppColors.primaryContainer.withOpacity(.07),
          blurRadius: blur,
          offset: const Offset(0, 4))
    ];

BoxDecoration cardDecoration(
        {Color color = Colors.white, double radius = 12}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xfff1f5f9)),
      boxShadow: softShadow(blur: 8),
    );

class AppFeedback {
  const AppFeedback._();

  static void success(BuildContext context, String message) {
    _show(context, message,
        icon: Icons.check_circle, background: AppColors.tertiaryContainer);
  }

  static void error(BuildContext context, Object error, {String? fallback}) {
    final message = _message(error, fallback: fallback);
    _show(context, message,
        icon: Icons.error_outline, background: AppColors.error);
  }

  static String _message(Object error, {String? fallback}) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    if (raw.isEmpty) {
      return fallback ?? 'Une erreur est survenue.';
    }
    final firstUsefulLine = raw
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => raw);
    return firstUsefulLine.length > 140
        ? '${firstUsefulLine.substring(0, 140)}...'
        : firstUsefulLine;
  }

  static void _show(BuildContext context, String message,
      {required IconData icon, required Color background}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: background,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Row(children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 12),
            Expanded(
                child: Text(message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: labelMd.copyWith(color: Colors.white))),
          ]),
        ),
      );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.text, this.icon, this.onTap});

  final String text;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
                colors: [Color(0xff0d9488), Color(0xff3b82f6)]),
            boxShadow: [
              BoxShadow(
                  color: AppColors.secondary.withOpacity(.18),
                  blurRadius: 16,
                  offset: const Offset(0, 8))
            ]),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white),
                const SizedBox(width: 8)
              ],
              Text(text, style: h3.copyWith(color: Colors.white))
            ]),
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: AppColors.secondaryContainer.withOpacity(.16),
          borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
                color: AppColors.secondaryContainer, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text,
            style: labelMd.copyWith(
                fontSize: 12, color: AppColors.onSecondaryContainer))
      ]),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.height = 12});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        color: const Color(0xfff1f5f9),
        child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
                widthFactor: value.clamp(0, 1),
                child: Container(
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [
                  AppColors.secondary,
                  AppColors.primaryContainer
                ]))))),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.action, this.icon});

  final String title;
  final String? action;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 8)
          ],
          Text(title, style: h2)
        ]),
        if (action != null)
          Text(action!,
              style:
                  labelMd.copyWith(color: AppColors.secondary, fontSize: 13)),
      ],
    );
  }
}

class CourseProgressTile extends StatelessWidget {
  const CourseProgressTile(
      {super.key,
      required this.image,
      required this.title,
      required this.progress,
      this.onTap});

  final String image;
  final String title;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: NetworkImageBox(image, width: 64, height: 64)),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: labelMd),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: ProgressBar(value: progress, height: 8)),
                  const SizedBox(width: 8),
                  Text('${(progress * 100).round()}%',
                      style:
                          caption.copyWith(color: AppColors.onSurfaceVariant))
                ])
              ]))
        ]),
      ),
    );
  }
}

class SimpleListTile extends StatelessWidget {
  const SimpleListTile(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      this.trailing,
      this.trailingColor});

  final IconData icon;
  final String title;
  final String subtitle;
  final IconData? trailing;
  final Color? trailingColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Row(children: [
        Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: AppColors.primaryContainer.withOpacity(.10),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.primaryContainer)),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: labelMd),
          Text(subtitle,
              style: caption.copyWith(color: AppColors.onSurfaceVariant))
        ])),
        if (trailing != null)
          Icon(trailing, color: trailingColor ?? Colors.blueGrey.shade300),
      ]),
    );
  }
}

class GradientCard extends StatelessWidget {
  const GradientCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [
              AppColors.primaryContainer,
              AppColors.tertiaryContainer
            ], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: softShadow(blur: 16)),
        child: child,
      );
}

class TimerPill extends StatelessWidget {
  const TimerPill({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
          color: AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: const Border(
              bottom:
                  BorderSide(color: AppColors.surfaceContainerHigh, width: 4))),
      child: Row(children: [
        const Icon(Icons.schedule, color: AppColors.secondary),
        const SizedBox(width: 8),
        Text(text, style: h2.copyWith(color: AppColors.secondary))
      ]));
}

class LoadingDots extends StatelessWidget {
  const LoadingDots({super.key});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        dot(1),
        const SizedBox(width: 4),
        dot(.6),
        const SizedBox(width: 4),
        dot(.3)
      ]);
  Widget dot(double opacity) => Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.secondaryContainer.withOpacity(opacity)));
}

class SplashDelay extends StatefulWidget {
  const SplashDelay({super.key, required this.child, required this.next});
  final Widget child;
  final Widget next;
  @override
  State<SplashDelay> createState() => _SplashDelayState();
}

class _SplashDelayState extends State<SplashDelay> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (mounted)
        Navigator.of(context).pushReplacement(FadeRoute(child: widget.next));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
