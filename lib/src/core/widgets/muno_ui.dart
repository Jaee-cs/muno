import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../features/profile/profile_provider.dart';
import '../theme/dark_theme.dart';
import '../theme/light_theme.dart';
import '../utils/formatters.dart';

/// ---------------------------------------------------------------------------
/// Muno UI kit
///
/// Shared components that mirror the reference design system
/// (referensi_desain / obsidian_reserve DESIGN.md):
///  - fixed blurred header (logo + wordmark / back + title)
///  - 5-slot bottom navigation with a docked centre action
///  - cards, section headers, pills, segmented control, transaction rows
///
/// All colour access goes through [MunoColors] so light/dark mode is always
/// correct and no screen hard-codes white backgrounds.
/// ---------------------------------------------------------------------------

/// Resolved Muno colour tokens for the current [Brightness].
class MunoColors {
  final bool isDark;
  const MunoColors._(this.isDark);

  static MunoColors of(BuildContext context) =>
      MunoColors._(Theme.of(context).brightness == Brightness.dark);

  /// surface / background
  Color get background => isDark ? MunoDarkTheme.backgroundColor : MunoLightTheme.backgroundColor;

  /// surface-container-lowest (cards)
  Color get card => isDark ? MunoDarkTheme.cardColor : MunoLightTheme.cardColor;

  /// surface-container-low
  Color get cardLow => isDark ? const Color(0xFF221F33) : const Color(0xFFF4F3FB);

  /// surface-container
  Color get surfaceContainer => isDark ? const Color(0xFF2A2740) : const Color(0xFFEEEDF5);

  /// surface-container-high
  Color get surfaceHigh => isDark ? const Color(0xFF332F4A) : const Color(0xFFE8E7EF);

  Color get border => isDark ? MunoDarkTheme.borderColor : MunoLightTheme.borderColor;
  Color get onSurface => isDark ? MunoDarkTheme.primaryTextColor : MunoLightTheme.primaryTextColor;
  Color get onSurfaceVariant =>
      isDark ? MunoDarkTheme.secondaryTextColor : MunoLightTheme.secondaryTextColor;
  Color get outline => isDark ? MunoDarkTheme.placeholderTextColor : MunoLightTheme.placeholderTextColor;

  /// primary violet — hero card, nav FAB, wordmark badge
  Color get ink => isDark ? const Color(0xFF8B5CF6) : const Color(0xFF6B38D4);
  Color get onInk => Colors.white;
  Color get inkSubtext => isDark ? const Color(0xFFD8CCF7) : const Color(0xFFCFC2F2);

  /// primary accent (links, active states, highlighted values)
  Color get blue => isDark ? MunoDarkTheme.linkColor : MunoLightTheme.linkColor;
  Color get blueSoft => isDark ? const Color(0xFF2E2350) : const Color(0xFFEDE9FE);

  Color get green => isDark ? const Color(0xFF4ADE80) : MunoLightTheme.greenColor;
  Color get greenSoft => isDark ? const Color(0xFF10352A) : MunoLightTheme.lightGreenBackground;

  Color get red => isDark ? const Color(0xFFFB7185) : MunoLightTheme.redColor;
  Color get redSoft => isDark ? const Color(0xFF3A1D2A) : MunoLightTheme.lightRedBackground;

  /// sky / info accent
  Color get sky => isDark ? const Color(0xFF60A5FA) : MunoLightTheme.secondaryColorToken;
  Color get skySoft => isDark ? const Color(0xFF14293F) : MunoLightTheme.secondarySoftColor;

  /// soft violet-tinted shadow used across cards
  Color get shadow => isDark
      ? Colors.black.withValues(alpha: 0.45)
      : const Color(0xFF6B38D4).withValues(alpha: 0.10);

  /// Hero / primary button gradient.
  List<Color> get gradient => isDark
      ? const [Color(0xFF7C3AED), Color(0xFF5B21B6)]
      : const [Color(0xFF8B5CF6), Color(0xFF6D28D9)];

  /// A soft neutral badge (used for neutral transaction icons).
  Color get neutralSoft => surfaceContainer;
}

/// Shared spacing / radius constants matching the reference tokens.
class MunoSizes {
  static const double radiusHero = 28;
  static const double radiusCard = 22;
  static const double radiusPanel = 20;
  static const double radiusRow = 16;
  static const double radiusPill = 999;
}

/// Tiny text-style helpers so screens don't repeat font configuration.
TextStyle munoDisplay(double size, Color color, {FontWeight weight = FontWeight.w700}) =>
    GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: weight, letterSpacing: -0.02 * size, height: 1.15, color: color);

TextStyle munoHeadline(double size, Color color, {FontWeight weight = FontWeight.w600}) =>
    GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: weight, letterSpacing: -0.01 * size, height: 1.25, color: color);

TextStyle munoBody(double size, Color color, {FontWeight weight = FontWeight.w400}) =>
    GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: weight, height: 1.4, color: color);

/// Resolves a category/wallet icon key to a Material icon.
IconData munoIconFor(String? key) => AppConstants.iconMap[key] ?? Icons.category_outlined;

/// ---------------------------------------------------------------------------
/// Logo / avatar
/// ---------------------------------------------------------------------------

/// Minimal wordmark badge used in place of the reference logo image.
class MunoLogoMark extends StatelessWidget {
  final double size;
  const MunoLogoMark({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/muno_app_icon.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Muno',
    );
  }
}

/// Circular avatar showing photo (when available) or initials fallback.
class MunoAvatar extends StatelessWidget {
  final String? initials;
  final String? photoUrl;
  final double size;
  final VoidCallback? onTap;
  const MunoAvatar({super.key, this.initials, this.photoUrl, this.size = 32, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final text = (initials == null || initials!.trim().isEmpty)
        ? ''
        : initials!.trim().substring(0, 1).toUpperCase();
    final hasPhoto = photoUrl != null && photoUrl!.trim().isNotEmpty;

    Widget fallback() => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: c.gradient,
            ),
            shape: BoxShape.circle,
          ),
          // No "?" placeholder: fall back to the Muno person glyph.
          child: text.isEmpty
              ? Icon(Icons.person_rounded, size: size * 0.55, color: c.onInk)
              : Text(
                  text,
                  style: munoHeadline(size * 0.42, c.onInk, weight: FontWeight.w700),
                ),
        );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 3))],
        ),
        clipBehavior: Clip.antiAlias,
        child: hasPhoto
            ? Image.network(
                photoUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => fallback(),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return fallback();
                },
              )
            : fallback(),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Top bar
/// ---------------------------------------------------------------------------

/// Fixed, blurred application header.
///
/// When [title] is null the header shows the Muno wordmark (tab root pages).
/// When [title] is provided it shows an optional back button and the title
/// (detail / form pages).
class MunoTopBar extends ConsumerWidget {
  final String? title;
  final bool showBack;
  final VoidCallback? onBack;
  final String? section;
  final Widget? trailing;
  final String? avatarInitials;
  final String? avatarPhotoUrl;
  final VoidCallback? onAvatarTap;
  final List<Widget> actions;

  const MunoTopBar({
    super.key,
    this.title,
    this.showBack = false,
    this.onBack,
    this.section,
    this.trailing,
    this.avatarInitials,
    this.avatarPhotoUrl,
    this.onAvatarTap,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MunoColors.of(context);
    final top = MediaQuery.of(context).padding.top;
    final isDetail = title != null;

    // Single source of truth: the signed-in user's profile. Pages may still
    // override explicitly, but by default every header shows the same avatar.
    final profile = ref.watch(profileProvider).valueOrNull;
    final initials = avatarInitials ?? profile?.name;
    final photoUrl = avatarPhotoUrl ?? profile?.photoUrl;
    final hasAvatar = initials != null || photoUrl != null;

    final Widget trailingWidget;
    if (trailing != null) {
      trailingWidget = trailing!;
    } else if (actions.isNotEmpty) {
      trailingWidget = Row(mainAxisSize: MainAxisSize.min, children: actions);
    } else if (hasAvatar) {
      trailingWidget = MunoAvatar(initials: initials, photoUrl: photoUrl, onTap: onAvatarTap);
    } else {
      // Unauthenticated pages (e.g. password recovery) have no avatar.
      trailingWidget = const SizedBox.shrink();
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: EdgeInsets.only(top: top),
          decoration: BoxDecoration(
            color: c.background.withValues(alpha: 0.85),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: c.isDark ? 0.25 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: SizedBox(
            height: 64,
            child: Padding(
              padding: EdgeInsets.only(left: isDetail ? 4 : 16, right: 16),
              child: Row(
                children: [
                  if (isDetail) ...[
                    if (showBack)
                      _IconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      ),
                    const MunoLogoMark(size: 28),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: munoHeadline(18, c.onSurface),
                      ),
                    ),
                  ] else ...[
                    const MunoLogoMark(size: 32),
                    const SizedBox(width: 8),
                    Text('Muno', style: munoHeadline(20, c.onSurface)),
                    const Spacer(),
                    if (section != null && section!.isNotEmpty) ...[
                      Text(
                        section!,
                        style: munoBody(14, c.onSurfaceVariant, weight: FontWeight.w700),
                      ),
                      const SizedBox(width: 10),
                    ],
                  ],
                  trailingWidget,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small circular icon button used inside the top bar.
class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: 20, color: c.onSurface),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Page wrappers
/// ---------------------------------------------------------------------------

/// Root/tab page: blurred header + scrollable body. Used inside [MainScaffold]
/// so the bottom navigation owns the FAB and the safe areas.
class MunoTabScaffold extends StatelessWidget {
  final MunoTopBar bar;
  final Widget child;
  const MunoTabScaffold({super.key, required this.bar, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return ColoredBox(
      color: c.background,
      child: Column(
        children: [
          bar,
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Detail/form page: a real [Scaffold] with header, body and optional FAB.
class MunoScaffold extends StatelessWidget {
  final MunoTopBar bar;
  final Widget child;
  final Widget? floatingActionButton;
  final Widget? bottomBar;
  final bool resizeToAvoidBottomInset;

  const MunoScaffold({
    super.key,
    required this.bar,
    required this.child,
    this.floatingActionButton,
    this.bottomBar,
    this.resizeToAvoidBottomInset = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Column(
        children: [
          bar,
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: bottomBar,
      floatingActionButton: floatingActionButton,
    );
  }
}

/// Standard horizontal page padding.
const EdgeInsets kMunoPagePadding = EdgeInsets.fromLTRB(16, 8, 16, 24);

/// Bottom padding that keeps content clear of the docked nav + FAB.
const EdgeInsets kMunoTabPadding = EdgeInsets.fromLTRB(16, 8, 16, 112);

/// ---------------------------------------------------------------------------
/// Bottom navigation
/// ---------------------------------------------------------------------------

/// A single bottom-navigation destination entry.
class MunoNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const MunoNavItem({required this.icon, required this.activeIcon, required this.label});
}

/// 5-slot bottom bar with a gap for the docked centre action.
///
/// [currentIndex] is a 0..3 branch index; the centre FAB is supplied by the
/// enclosing [Scaffold] via `floatingActionButtonLocation: centerDocked`.
class MunoBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<MunoNavItem> items;

  const MunoBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final left = items.take(2).toList();
    final right = items.skip(2).toList();

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: c.card.withValues(alpha: 0.92),
            border: Border(top: BorderSide(color: c.border)),
            boxShadow: [
              BoxShadow(
                color: c.shadow,
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 64,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _navItem(c, 0, left[0]),
                  _navItem(c, 1, left[1]),
                  const SizedBox(width: 64),
                  _navItem(c, 2, right[0]),
                  _navItem(c, 3, right[1]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(MunoColors c, int index, MunoNavItem item) {
    final selected = currentIndex == index;
    final color = selected ? c.blue : c.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? c.blueSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
              ),
              child: Icon(selected ? item.activeIcon : item.icon, size: 22, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: munoBody(10, color, weight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Building blocks
/// ---------------------------------------------------------------------------

/// Section header: title on the left, optional trailing widget on the right.
class MunoSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  const MunoSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: 8),
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Text(title, style: munoHeadline(18, c.onSurface, weight: FontWeight.w700)),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// Rounded white surface card.
class MunoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;
  final bool elevated;

  const MunoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = MunoSizes.radiusPanel,
    this.color,
    this.onTap,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border),
        boxShadow: elevated
            ? [BoxShadow(color: c.shadow, blurRadius: 18, offset: const Offset(0, 6))]
            : null,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: content,
    );
  }
}

/// 40x40 rounded icon badge used by transaction rows and list tiles.
class MunoIconBadge extends StatelessWidget {
  final IconData icon;
  final Color? background;
  final Color? foreground;
  final double size;
  final double radius;

  const MunoIconBadge({
    super.key,
    required this.icon,
    this.background,
    this.foreground,
    this.size = 40,
    this.radius = MunoSizes.radiusRow,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? c.neutralSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: size * 0.5, color: foreground ?? c.onSurface),
    );
  }
}

/// Small uppercase pill with an optional leading dot.
class MunoPill extends StatelessWidget {
  final String text;
  final Color? background;
  final Color? foreground;
  final bool dot;
  final Color? dotColor;
  final IconData? icon;

  const MunoPill({
    super.key,
    required this.text,
    this.background,
    this.foreground,
    this.dot = false,
    this.dotColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final fg = foreground ?? c.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? c.surfaceContainer,
        borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dotColor ?? c.green, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(text, style: munoBody(10, fg, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Full-width segmented control (e.g. Income/Expense or Monthly/Weekly).
class MunoSegment extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const MunoSegment({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.cardLow,
        borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: c.gradient,
                        )
                      : null,
                  color: selected ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
                  boxShadow: selected
                      ? [BoxShadow(color: c.shadow, blurRadius: 12, offset: const Offset(0, 4))]
                      : null,
                ),
                child: Text(
                  labels[i],
                  style: munoBody(
                    13,
                    selected ? c.onInk : c.onSurfaceVariant,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// A single transaction row (40px badge, title/subtitle, amount + status).
class MunoTransactionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String amountText;
  final Color amountColor;
  final String statusText;
  final Color statusColor;
  final Color? iconBackground;
  final Color? iconForeground;
  final VoidCallback? onTap;

  const MunoTransactionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.amountColor,
    required this.statusText,
    required this.statusColor,
    this.iconBackground,
    this.iconForeground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MunoSizes.radiusRow),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            MunoIconBadge(
              icon: icon,
              size: 44,
              radius: 16,
              background: iconBackground ?? c.neutralSoft,
              foreground: iconForeground ?? c.onSurface,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: munoBody(12, c.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(amountText, style: munoBody(14, amountColor, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  statusText.toUpperCase(),
                  style: munoBody(10, statusColor, weight: FontWeight.w600)
                      .copyWith(letterSpacing: 0.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact statistic card (label, value, small icon badge, footnote).
class MunoStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String? footnote;
  final Color? footnoteColor;

  const MunoStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    this.footnote,
    this.footnoteColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return MunoCard(
      radius: MunoSizes.radiusCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: munoBody(12, c.onSurfaceVariant, weight: FontWeight.w500)),
              const Spacer(),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
                child: Icon(icon, size: 15, color: iconForeground),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: munoHeadline(18, c.onSurface)),
          if (footnote != null) ...[
            const SizedBox(height: 4),
            Text(footnote!, style: munoBody(10, footnoteColor ?? c.onSurfaceVariant, weight: FontWeight.w500)),
          ],
        ],
      ),
    );
  }
}

/// Horizontal wallet "account" card used in the dashboard strip.
class MunoWalletCard extends StatelessWidget {
  /// Short monogram shown in the square badge (e.g. "BCA").
  final String code;
  final String typeLabel;
  final String amount;
  final Color codeBackground;
  final Color codeForeground;
  final VoidCallback? onTap;

  const MunoWalletCard({
    super.key,
    required this.code,
    required this.typeLabel,
    required this.amount,
    required this.codeBackground,
    required this.codeForeground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 176,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(MunoSizes.radiusPanel),
          boxShadow: [BoxShadow(color: c.shadow, blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Wallet identity badge (kept as the primary identifier).
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: codeBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(code, style: munoHeadline(12, codeForeground, weight: FontWeight.w700)),
                ),
                const Spacer(),
                // Wallet type - larger and darker for readability.
                Text(typeLabel, style: munoBody(12, c.onSurface, weight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 16),
            Text(amount, maxLines: 1, overflow: TextOverflow.ellipsis, style: munoBody(16, c.onSurface, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

/// Label + field wrapper used by forms to match the reference spacing.
class MunoFieldLabel extends StatelessWidget {
  final String text;
  const MunoFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(text, style: munoBody(12, c.onSurfaceVariant, weight: FontWeight.w600)),
    );
  }
}

/// Reference-styled input decoration for [TextField]/[TextFormField].
InputDecoration munoInputDecoration(
  BuildContext context, {
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final c = MunoColors.of(context);
  return InputDecoration(
    hintText: hint,
    hintStyle: munoBody(15, c.outline),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: c.card,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c.blue, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c.red),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c.red, width: 1.6),
    ),
  );
}

/// Soft filled input used by the auth screens (pastel fill, no outline until
/// focused) — mirrors the "aesthetic pastel" login mockup.
InputDecoration munoSoftInputDecoration(
  BuildContext context, {
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final c = MunoColors.of(context);
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: munoBody(15, c.outline),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: c.cardLow,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(Colors.transparent, 0),
    enabledBorder: border(Colors.transparent, 0),
    focusedBorder: border(c.blue, 1.6),
    errorBorder: border(c.red, 1),
    focusedErrorBorder: border(c.red, 1.6),
  );
}

/// Reference-styled primary action button.
class MunoPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final IconData? trailingIcon;
  final Color? color;

  const MunoPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
    this.trailingIcon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final enabled = !loading && onPressed != null;
    final baseColors = color != null ? [color!, color!] : c.gradient;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: enabled
                ? baseColors
                : baseColors.map((e) => e.withValues(alpha: 0.5)).toList(),
          ),
          borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
          boxShadow: enabled && color == null
              ? [BoxShadow(color: c.shadow, blurRadius: 18, offset: const Offset(0, 8))]
              : null,
        ),
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: c.onInk,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: c.onInk,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MunoSizes.radiusPill)),
          ),
          child: loading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, valueColor: AlwaysStoppedAnimation(c.onInk)),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: 8),
                    ],
                    Text(label, style: munoBody(15, c.onInk, weight: FontWeight.w700)),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      Icon(trailingIcon, size: 20),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Aesthetic-pastel additions (redesign v2)
/// ---------------------------------------------------------------------------

/// Gradient violet "balance" hero card used on the dashboard.
class MunoHeroCard extends StatelessWidget {
  final String? label;
  final String amount;
  final String? footnote;
  final bool obscured;
  final VoidCallback? onToggleObscure;
  final Widget? trailing;

  const MunoHeroCard({
    super.key,
    this.label,
    required this.amount,
    this.footnote,
    this.obscured = false,
    this.onToggleObscure,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: c.gradient,
        ),
        borderRadius: BorderRadius.circular(MunoSizes.radiusHero),
        boxShadow: [
          BoxShadow(
            color: (c.isDark ? Colors.black : c.blue).withValues(alpha: c.isDark ? 0.4 : 0.32),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -50,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (onToggleObscure != null)
                    GestureDetector(
                      onTap: onToggleObscure,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  if (label != null) ...[
                    if (onToggleObscure != null) const SizedBox(width: 8),
                    Text(
                      label!,
                      style: munoBody(12, Colors.white.withValues(alpha: 0.85), weight: FontWeight.w600),
                    ),
                  ],
                  const Spacer(),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 14),
              Text(
                amount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: munoDisplay(34, Colors.white, weight: FontWeight.w800),
              ),
              if (footnote != null) ...[
                const SizedBox(height: 8),
                Text(
                  footnote!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: munoBody(11, Colors.white.withValues(alpha: 0.9), weight: FontWeight.w500),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Selectable pill chip (e.g. transaction filters).
class MunoFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  const MunoFilterChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: c.gradient)
              : null,
          color: selected ? null : c.card,
          borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
          border: Border.all(color: selected ? Colors.transparent : c.border),
          boxShadow: selected
              ? [BoxShadow(color: c.shadow, blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: selected ? c.onInk : c.onSurfaceVariant),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: munoBody(13, selected ? c.onInk : c.onSurfaceVariant,
                  weight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill search input used on list screens.
class MunoSearchField extends StatelessWidget {
  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFilterTap;

  const MunoSearchField({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 20, color: c.outline),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    style: munoBody(14, c.onSurface),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: munoBody(14, c.outline),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onFilterTap != null) ...[
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onFilterTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
                border: Border.all(color: c.border),
              ),
              child: Icon(Icons.tune_rounded, size: 20, color: c.onSurface),
            ),
          ),
        ],
      ],
    );
  }
}

/// Category breakdown row with a progress bar (statistics screen).
class MunoProgressRow extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String title;
  final String trailingText;
  final double fraction;
  final Color barColor;

  const MunoProgressRow({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.title,
    required this.trailingText,
    required this.fraction,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              MunoIconBadge(
                icon: icon,
                size: 38,
                radius: 13,
                background: iconBackground,
                foreground: iconForeground,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: munoBody(14, c.onSurface, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Text(trailingText, style: munoBody(13, c.onSurface, weight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
            child: LinearProgressIndicator(
              value: fraction.clamp(0, 1).toDouble(),
              minHeight: 7,
              backgroundColor: c.surfaceContainer,
              valueColor: AlwaysStoppedAnimation(barColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small square pastel quick-action button with a label underneath.
class MunoQuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  const MunoQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 24, color: foreground),
          ),
          const SizedBox(height: 8),
          Text(label, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Violet gradient brand header used on the auth (login/register) screens.
class MunoAuthHeader extends StatelessWidget {
  final String subtitle;
  const MunoAuthHeader({super.key, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: c.gradient,
        ),
        borderRadius: BorderRadius.circular(MunoSizes.radiusHero),
        boxShadow: [
          BoxShadow(
            color: c.blue.withValues(alpha: c.isDark ? 0.4 : 0.3),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -30,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/muno_app_icon.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                        semanticLabel: 'Muno',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Muno', style: munoHeadline(22, Colors.white, weight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                subtitle,
                style: munoBody(14, Colors.white.withValues(alpha: 0.92)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
