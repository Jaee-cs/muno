# Muno UI — Design System v2 ("Aesthetic Pastel Violet")

Redesign applied from `referensi_desain_v2/stitch_minimalist_finance_app_design/`.
The single source of truth for colours/shapes/typography is
`lib/src/core/widgets/muno_ui.dart` (`MunoColors`, `MunoSizes`, `munoDisplay/Headline/Body`).
Never hard-code colours in screens — always use `MunoColors.of(context)`.

## Tokens
- Font: **Plus Jakarta Sans** (via `GoogleFonts.plusJakartaSans`, wrapped by `munoDisplay/munoHeadline/munoBody`).
- Background `#F8F7FF` (dark `#14121F`), card `#FFFFFF` (dark `#1E1B2E`).
- Primary violet `#6B38D4` (dark `#8B5CF6`); hero/button **gradient** `#8B5CF6 → #6D28D9` (`c.gradient`).
- Pastel lilac `c.blueSoft` `#EDE9FE`; success `c.green`/`c.greenSoft`; danger `c.red`/`c.redSoft`; sky `c.sky`/`c.skySoft`.
- Radii: hero 28, card 22, panel 20, row 16, pill 999.
- Shadows: soft violet-tinted (`c.shadow`).

## Component API (all in `muno_ui.dart`)
- `MunoTopBar`, `MunoTabScaffold`, `MunoScaffold`, `MunoBottomNav`, `MunoNavItem`
- `MunoCard`, `MunoSectionHeader`, `MunoIconBadge`, `MunoPill`, `MunoSegment`
- `MunoTransactionTile`, `MunoStatCard`, `MunoWalletCard`, `MunoFieldLabel`
- `munoInputDecoration(context, hint:, prefixIcon:, suffixIcon:)`, `MunoPrimaryButton` (gradient pill)
- **New**: `MunoHeroCard(label, amount, footnote, obscured, onToggleObscure, trailing)`,
  `MunoFilterChip(label, icon, selected, onTap)`, `MunoSearchField(hint, controller, onChanged, onFilterTap)`,
  `MunoProgressRow(icon, iconBackground, iconForeground, title, trailingText, fraction, barColor)`,
  `MunoQuickAction(icon, label, background, foreground, onTap)`
- Helpers: `munoIconFor(key)`, `kMunoPagePadding`, `kMunoTabPadding`.
- `c.gradient` → `List<Color>` for `LinearGradient`.

## Rules
- Keep all existing logic: providers, Riverpod, go_router navigation, l10n strings (never hard-code UI text).
- Keep ID/EN localisation and light/dark theme working.
- Screens must remain scrollable and avoid overflow.
