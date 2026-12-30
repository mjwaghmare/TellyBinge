# PopVerse Design System

This document outlines the core visual language, design tokens, typography,
spacing scale, component patterns, and UI rules for the **PopVerse** mobile
application.

---

## 1. 🎨 Color Palette & Theme Tokens

All color references in the application **must** consume `AppColors` tokens
defined in [`lib/core/theme/app_colors.dart`](lib/core/theme/app_colors.dart)
or semantic properties from `Theme.of(context)`. Direct raw hex colors in
widgets are strictly prohibited.

### Brand Colors
| Token Name | Hex Value | Preview | Usage |
| :--- | :--- | :--- | :--- |
| `AppColors.primary` | `#F4F4F5` | Gallery Monochrome | Primary brand accent (Dark Mode buttons, tabs, highlights) |
| `AppColors.lightPrimary` | `#18181B` | Zinc Ink | Primary brand accent in Light Mode (WCAG AAA 17.7:1 contrast on white) |
| `AppColors.primaryDark` | `#D4D4D8` | Pressed Zinc | Pressed states, secondary brand accents |
| `AppColors.primaryLight` | `#FFFFFF` | Crisp White | Dark mode highlights, badge background accents |
| `AppColors.lightPrimaryContainer` | `#E4E4E7` | Soft Neutral | Light mode active chip, tab, and progress track fills |
| `AppColors.lightOnPrimaryContainer` | `#18181B` | Zinc Ink | Text/icons on `lightPrimaryContainer` |

### Status Colors (`StatusColors` ThemeExtension)
Show lifecycle and watch progress take their colors from
[`StatusColors`](lib/core/theme/status_colors.dart), read with
`context.statusColors`. Map a status to a `StatusTone`; never pick a hue for a
status directly. Each hue has **one** meaning:

| Tone | Hue | Foreground (dark / light) | Means |
| :--- | :--- | :--- | :--- |
| `airing` | Blue | `#64B5F6` / `#1D4ED8` | Returning, new, upcoming, in production; upcoming movies |
| `complete` | Green | `#4ADE80` / `#166534` | Watched, finished, up to date |
| `inactive` | Grey | `#A1A1AA` / `#4B5563` | Ended, haven't started, unknown |
| `paused` | Amber | `#FBBF24` / `#92400E` | Stopped watching (a choice, not an error) |
| `cancelled` | Red | `#FF6B6B` / `#B91C1C` | Cancelled shows only |

Each tone also has a tinted `…Container` background. Completion controls use
`completeFill` **`#15803D`** in both themes, always with white on top (5.0:1):
check buttons, the finished-season progress bar, swipe-to-watch backgrounds.
The activity calendar ramp is in the same green family.

### Other Accent Tokens
| Token Name | Hex | Usage |
| :--- | :--- | :--- |
| `AppColors.accentBlue` | `#1E88E5` | Placeholder media icons & secondary action accents |
| `AppColors.error` | `#E53935` | Destructive buttons, error alerts, removing items (not statuses) |
| `AppColors.success` | `#4CAF50` | System "it worked" confirmations (snackbars, sync). Not for watched state: use `complete` |
| `AppColors.brandGreen` | `#6B8E23` | Decorative gradients only. Not for watched state or checkmarks |

### 3-Tier Surface Hierarchy (Dark & Light)
| Token Name | Dark Hex | Light Hex | Tier / Usage |
| :--- | :--- | :--- | :--- |
| `AppColors.background` / `darkBackground` | `#0D0D0D` | `#FAFAFA` | **Level 0 (Canvas):** Scaffold screen background |
| `AppColors.surface` | `#161616` | `#FFFFFF` | **Level 1 (Cards & Sheets):** Content cards, bottom sheets (elevation 0, 1px border: `#2C2C2E` / `#E4E4E7`) |
| `AppColors.surfaceElevated` | `#242424` | `#F4F4F5` | **Level 2 / Inset:** Dark modals; light inputs & placeholders |
| `AppColors.borderDark` / `borderLight` | `#2C2C2E` | `#E4E4E7` | Dividers, chip outlines, input borders |

### Text Color Tokens
| Token Name | Dark Hex | Light Hex | Usage |
| :--- | :--- | :--- | :--- |
| `AppColors.textPrimary` | `#F4F4F5` | `#18181B` | Primary body text and headers (92% off-white anti-halation in Dark, Zinc 900 in Light) |
| `AppColors.textSecondary` | `#A1A1AA` | `#52525B` | Subtitles, metadata, secondary text (Zinc neutral) |
| `AppColors.textTertiary` | `#8E8E93` | `#686870` | Inactive icons, subtle text, placeholder hints (WCAG AA ≥ 5.0:1 on all light surfaces) |
| `context.onPrimary` | `#0D0D0D` | `#FFFFFF` | Text and icons on a `context.primary` fill. Dark-mode primary is near-white, so never hardcode white here |
| `AppColors.textOnPrimary` | `#FFFFFF` | `#FFFFFF` | White, for saturated fills only (e.g. `completeFill`, `error`) |

---

## 2. 🔤 Typography System

Typography is driven globally by **Google Fonts Plus Jakarta Sans** via `AppTheme` and `AppTextStyles` in
[`lib/core/theme/app_text_styles.dart`](lib/core/theme/app_text_styles.dart).

| Style Token | Font Size | Weight | Line Height / Case | Common Usage |
| :--- | :--- | :--- | :--- | :--- |
| `AppTextStyles.xxs` / `xxsMedium` / `xxsBold` | 11.0pt | Normal / w500 / w700 | Regular | Badges, units, captions under posters |
| `AppTextStyles.xs` | 12.0pt | Normal | Regular | Timestamps, small metadata |
| `AppTextStyles.xsMedium` | 12.0pt | Medium (w500) | Regular | Bottom nav labels, tags |
| `AppTextStyles.sm` | 14.0pt | Normal | Regular | Body text, list descriptions |
| `AppTextStyles.smMedium` | 14.0pt | Medium (w500) | Regular | Subtitles, input field values |
| `AppTextStyles.smBold` | 14.0pt | Bold (w700) | Regular | Button text, chip labels |
| `AppTextStyles.md` | 16.0pt | Normal | Regular | Standard card body text |
| `AppTextStyles.mdMedium` | 16.0pt | Medium (w500) | Regular | List tile titles |
| `AppTextStyles.mdBold` | 16.0pt | Bold (w700) | Regular | Action headers, section titles |
| `AppTextStyles.lg` | 20.0pt | SemiBold (w600) | Regular | AppBar titles, modal headers |
| `AppTextStyles.xl` | 24.0pt | Bold (w700) | Regular | Page hero titles |
| `AppTextStyles.xxl` | 32.0pt | Bold (w700) | Regular | Hero stats numbers |
| `AppTextStyles.display` | 38.0pt | ExtraBold (w800) | Tight | Login headline only |

**Seven sizes, no others:** 11, 12, 14, 16, 20, 24, 32 (`AppFontSize.xxs` to
`xxl`), plus the 38pt login headline. Pick the style with the right size instead
of writing `copyWith(fontSize: …)`. Nothing in the UI goes below 11pt.
Artwork is exempt: the polaroid share card, the Top 5 rank numerals, the scaled
onboarding genre tiles, the TMDB logo tile, and emoji.

### Display & Editorial Tokens (Unified Plus Jakarta Sans)
All UI typography uses **Plus Jakarta Sans** exclusively, relying on weight, size, and tracking for hierarchy:

| Style Token | Font Family | Style / Weight | Usage |
| :--- | :--- | :--- | :--- |
| `AppTextStyles.posterTitle` | **Plus Jakarta Sans** | ExtraBold (32pt) | Large landing headlines & rank numbers |
| `AppTextStyles.posterHeader` | **Plus Jakarta Sans** | Bold (20pt) | Base for section headings. Use `SectionTitle` rather than styling it by hand |
| `AppTextStyles.posterStat` | **Plus Jakarta Sans** | Bold (20pt) | Live countdown digits & profile stat numbers |
| `AppTextStyles.editorialTagline`| **Plus Jakarta Sans** | Medium Italic (14pt) | Movie / TV show official taglines |
| `AppTextStyles.editorialQuote` | **Plus Jakarta Sans** | Medium Italic (16pt) | Critic reviews and spotlight quotes |
| `AppTextStyles.editorialTitle` | **Plus Jakarta Sans** | Bold (24pt) | Featured headers |

### Tabular Figures (`FontFeature.tabularFigures()`)
For live countdown timers, ratings, and stats counters, always apply `.withTabularFigures()` or `fontFeatures: const [FontFeature.tabularFigures()]` to ensure fixed-width digits and prevent UI jitter as numerical values update.

### Headings
Two levels, from [`section_header.dart`](lib/core/widgets/section_header.dart).
Both are announced as headings by screen readers.

| Widget | Look | Use for |
| :--- | :--- | :--- |
| `SectionHeader` / `SectionTitle` | 20pt bold, sentence case, primary text | Page sections: Explore rows (with "See all"), "Cast & crew", "More like this", "Where to watch", "Known for" |
| `GroupLabel` | Small centred pill, upper case, secondary text | Groups inside a list: Shows / Movies "Watch next", "Tomorrow", days, months. Upcoming headings come from `groupUpcoming`, so both tabs match |

Write section titles in sentence case ("More like this", not "MORE LIKE THIS"),
at most 25 characters when there is a "See all" beside them. Don't repeat a
filter that already shows on the page.
Profile's collapsible groups (dot + count + chevron) are a separate pattern.

### List cards
Every list-view row on the Shows and Movies tabs is a
[`TicketCard`](lib/core/widgets/ticket_card.dart): poster, details, and a stub
behind a dashed tear line. Put the one fact that list is about on the stub
(`TicketStubFact` or `TicketStubCountdown`), never a second copy of it in the
details. Only the watched action tears the stub. `TicketCard` plays the tear's
vibration itself, so callers don't add their own. Wrap it in
[`TicketSwipe`](lib/core/widgets/ticket_swipe.dart) for swipe actions: the rip
follows the finger. After every tear, set `isLoading` for
`TicketCard.shimmerDuration` before saving: only that card shimmers, and it
never moves or leaves the list before the shimmer has played.

`RankTicket`, from the same file, is the numbered poster in Explore's Top 5.

`SurpriseMeCard`, under the Top 5, is the only way into Surprise Me inside the
app. The bottom bar holds the four tabs and nothing else.

### Watch progress on posters
Use [`PosterProgressBar`](lib/core/widgets/poster_progress_bar.dart), 4pt in from
the poster's edges. Don't put a bare bar on the edge: white disappears into the
page in light mode.

### Image sizes
Ask TMDB for an image close to the size it is drawn at. Posters in lists and
grids use `w342` on every screen, so a poster is downloaded once and shared.
`w780` is for full-width art. Bundled pictures are WebP, at most about four
times the size they are shown at.

### Dates
Format every date with [`DateFormats`](lib/core/utils/date_formats.dart).
Dates are day-first, use a short month, never use all caps, and have no leading zeros.

| Helper | Example | Use for |
| :--- | :--- | :--- |
| `full` / `fullOf` | `1 Dec 2017` | Any specific date (release, air, watched) |
| `dayMonth` | `1 Dec` | Tight spots where the year is obvious |
| `monthYear` / `monthYearOf` | `Dec 2017` | Poster captions |
| `monthTitle` | `December 2017` | Calendar / month headings |
| `spoken` | `1 December 2017` | Screen-reader labels |

Don't build date strings from month-name lists or new `DateFormat(...)`
patterns in widgets.

---

## 3. 📐 Spacing & Grid System

All layouts **must** follow the 4pt/8pt grid system utilizing `AppSpacing`
tokens in [`lib/core/theme/app_spacing.dart`](lib/core/theme/app_spacing.dart).

### Spacing Scale
- `AppSpacing.xxs` = **4.0pt**
- `AppSpacing.xs` = **8.0pt**
- `AppSpacing.sm` = **12.0pt**
- `AppSpacing.md` = **16.0pt** (Standard screen padding)
- `AppSpacing.lg` = **20.0pt**
- `AppSpacing.xl` = **24.0pt**
- `AppSpacing.xxl` = **32.0pt**
- `AppSpacing.xxxl` = **48.0pt**
- `AppSpacing.huge` = **64.0pt**

### Layout Helpers
- **Horizontal Gap Widgets**: `AppSpacing.gapW4`, `AppSpacing.gapW8`,
  `AppSpacing.gapW12`, `AppSpacing.gapW16`, `AppSpacing.gapW20`,
  `AppSpacing.gapW24`, `AppSpacing.gapW32`
- **Vertical Gap Widgets**: `AppSpacing.gapH4`, `AppSpacing.gapH8`,
  `AppSpacing.gapH12`, `AppSpacing.gapH16`, `AppSpacing.gapH20`,
  `AppSpacing.gapH24`, `AppSpacing.gapH32`, `AppSpacing.gapH48`
- **Padding Insets**: `AppSpacing.allXXS`, `AppSpacing.allXS`,
  `AppSpacing.allSM`, `AppSpacing.allMD`, `AppSpacing.allLG`, `AppSpacing.allXL`

### Corner Radius
From [`app_radius.dart`](lib/core/theme/app_radius.dart). Don't use raw numbers
or `AppSpacing` values for corners.

| Token | Value | Use for |
| :--- | :--- | :--- |
| `AppRadius.xs` | 4pt | Badges and tags, calendar cells |
| `AppRadius.sm` | 8pt | Posters in lists, thumbnails, icon tiles, small buttons, swipeable rows |
| `AppRadius.md` | 12pt | **Default:** cards, buttons, inputs, bottom sheet corners |
| `AppRadius.lg` | 16pt | Large cards and hero artwork |
| `AppRadius.xl` | 24pt | Dialogs and other large floating surfaces |
| `AppRadius.full` | 999pt | Pills, filter chips, count bubbles, progress bars, drag handles |

When one rounded box sits inside another, subtract the gap so the corners stay
parallel: `AppRadius.md - 1` inside a 12pt card with a 1pt border.

---

## 4. 🧩 Component Conventions

### Cards & Surfaces
- **Border Radius**: Default card radius is **12pt** (`BorderRadius.circular(AppRadius.md)`).
- **Elevation**: Elevation `2.0` for content cards; `0.0` with subtle border for flat surfaces.
- **Background**: Uses `Theme.of(context).cardColor` or `AppColors.surfaceDarkAlt` in modals.

### Buttons & Interactive Targets
- **Elevated Button**: Primary brand action button with `context.primary`
  background, `context.onPrimary` text, `smBold` label, **48pt minimum
  height** (`minimumSize: Size.fromHeight(48)`), **12pt border radius**,
  `elevation: 0`. Don't hardcode the label color in the `Text` style, so the
  button's own enabled and disabled colors apply.
- **Disabled Button**: must look disabled. Use a neutral fill (`borderLight` /
  `borderDark`) with a `context.textSecondary` label
  (`disabledBackgroundColor` / `disabledForegroundColor`). While an action is
  in progress, keep the primary fill behind the spinner.
- **Secondary Button** (Cancel next to a primary action): `OutlinedButton` with
  a `lightBackground` / `surface` fill and a `borderLight` / `borderDark`
  outline, same height and radius as the primary button.
- **Destructive Button**: `AppColors.error` background with `textOnPrimary` text.
- **Touch Target Minimum**: Every interactive element (icon buttons, text buttons, cards) must maintain a minimum **48x48dp** touch target.

### Status & Watchlist Controls
- **Status chips**: `StatusBadge(label, tone)` from
  [`status_badge.dart`](lib/core/widgets/status_badge.dart). The default
  `tonal` variant is for app surfaces. Pass `onDarkBackdrop: true` on hero
  images. Use `variant: StatusBadgeVariant.overlay` (dark scrim, coloured dot,
  white text) for badges drawn on poster art.
- **Watched checks**: `AnimatedCheckButton` defaults to `completeFill`. Don't
  pass a custom green.
- **Add to watchlist**: once a title is added, the button becomes
  `InWatchlistButton` ("In watchlist ✓", or "In watchlist · Stopped") instead of
  disappearing. Tapping it opens the title's actions sheet. It never removes
  the title directly.
- **Favorite (heart)**: favoriting an untracked title adds it to the
  watchlist as well, instead of showing an error.

### Wording

| Say | For | Not |
| :--- | :--- | :--- |
| PopVerse, TMDB | The app, the data source | Popverse, TMDb |
| Add to watchlist / Remove from watchlist | Shows and movies | Track show, Stop tracking |
| Stop watching / Resume watching | Hiding a show but keeping its progress | Pause |
| Shows tab, Movies tab | Where things are | Dashboard |
| Try again | Every retry button | Retry |

- **Capitals**: only the first word on buttons, menu items, sheet questions and
  messages. Tabs, group labels and small badges are in capitals.
- **Removing a show** deletes its episode progress. Always go through
  [`confirmAndRemoveShow`](lib/features/dashboard/presentation/widgets/remove_show_confirmation.dart).
- **Settings rows** get a subtitle only when it adds something the title
  doesn't say.
- **Emoji** are fine in messages people send. In the app's own screens, use an
  `Icon`: older phones lack newer emoji.
- **Errors** say what failed and what to do next. Never show an exception.

### Legal pages
The Privacy Policy and the Terms use
[`LegalPage`](lib/features/profile/presentation/widgets/legal_page.dart): headings
and text, no cards or badges. Change the effective date when the text changes.

### Ratings
Show every TMDB score with [`RatingLabel`](lib/core/widgets/rating_label.dart).

| Form | Looks like | Use for |
| :--- | :--- | :--- |
| `RatingLabel(score)` | ★ 8.8 | Cards and captions |
| `RatingLabel.onPoster(score)` | ★ 8.8 in a dark pill | On top of poster art |
| `RatingLabel.details(score, voteCount: …)` | ★ 8.8 / 10 (1.2K ratings) | Show, movie and episode details; also words a missing score |

The star is `context.primary`, or white on posters. Never gold: that is for
achievements. Check `RatingFormat.isMeaningful` before the first two forms.

### Back, Close & Selection
One of each, from [`app_nav_buttons.dart`](lib/core/widgets/app_nav_buttons.dart)
and [`selection_mark.dart`](lib/core/widgets/selection_mark.dart). Back and close
have a 48dp tap area and a screen-reader label built in.

| Control | Widget | Notes |
| :--- | :--- | :--- |
| Back | `AppBackButton` | `AppBackButton.onImage()` over hero images. An `AppBar` with no `leading` gets the same icon from the theme |
| Close / dismiss | `AppCloseButton` | `AppCloseButton.onImage()` over photos, posters and video |
| Clear a text field | `Icons.cancel_rounded`, 18pt | Not a close button; give it a "Clear…" tooltip |
| Selected option | `SelectionMark` | Filled circle with a tick, empty ring when not selected. In `AppActionSheet` menus pass `showUnselected: false` |
| On / off setting | `Switch.adaptive` | Settings only |
| Watched | `AnimatedCheckButton` | Green. Never use it for choosing an option |

The tick is always `Icons.check_rounded`.

### Bottom Sheets & Modals
- **Chrome**: 12pt top corners, `surfaceElevated` / `lightSurfaceElevated`
  background and a 36×4 drag handle. Use `AppBottomSheet.show()`, or
  `AppBottomSheet.shape` / `backgroundColor()` / `AppSheetHandle` for sheets
  that paint their own container ([`app_bottom_sheet.dart`](lib/core/widgets/app_bottom_sheet.dart)).
- **Option menus & single-choice pickers**: `AppActionSheet` — icon tile, label,
  optional subtitle; pass `SelectionMark(selected: …, showUnselected: false)` as
  `trailing`. Apply the choice on tap (no Apply/Cancel).
- **Confirmations**: `AppConfirmSheet` — icon, title, message, Cancel + Confirm.
  Destructive actions are red; neutral questions pass `isDestructive: false`.
  Don't use `AlertDialog` or `PopupMenuButton` for these.
- **Centred sheets** (confirmations, sign-in prompt, info sheets): 20pt side
  padding, `AppSheetIcon` (56px circle, violet or red tint), `lg` bold title,
  `sm` secondary message, then 48pt buttons. Spacing: handle → 24 → icon →
  16 → title → 8 → message → 24 → buttons.
- **Good news that isn't an answer to a tap** (achievement unlocked) never opens
  a sheet by itself: use an `AppSnackbar` with a "View" button. Wait with
  `AppSnackbar.whenClosed` so it can't cut an Undo short.
- **Inputs inside a sheet**: fill with `lightBackground` / `surface` so they
  stand out from the sheet background.
- **Exceptions**: full-screen browsing sheets (Surprise Me) keep a Level 1
  background so their grey poster placeholders stay visible; the trailer player
  stays black; sheets with a full-bleed header image skip the drag handle.

---

## 5. 🚫 Non-Negotiable UI Rules

1. **No Hardcoded Hex Colors**: Never use `Color(0xFF...)` directly inside
   feature widget files. Use `AppColors` tokens.
2. **No Hardcoded Spacing**: Never use arbitrary pixel numbers like
   `SizedBox(height: 17)` or `EdgeInsets.all(19)`. Use `AppSpacing` tokens.
3. **Dark Mode First**: Support both Dark and Light mode dynamically via `Theme.of(context)`.
4. **Accessibility**: Ensure touch targets are >= 48x48dp and contrast complies with WCAG AA.
   Put a "•" between facts with [`MetaDot`](lib/core/widgets/meta_dot.dart), or
   pass `spokenMeta(line)` as the `semanticsLabel` of a joined line, so it isn't
   read aloud. Never put a second button inside a `ListTile` or `ExpansionTile`:
   they merge it into the row, and screen readers press it instead of the row.
5. **One Meaning Per Color**: Status hues come only from `StatusColors` (see
   §1). Red never marks a user's own choice (e.g. stopped/paused).
6. **Shared Formats**: Dates go through `DateFormats` and section headings
   through `SectionHeader` / `SectionTitle`. Don't hand-roll either.
7. **No Raw Radii or Font Sizes**: Use `AppRadius` and `AppTextStyles` /
   `AppFontSize`. `test/core/theme/design_tokens_test.dart` fails on raw numbers.
