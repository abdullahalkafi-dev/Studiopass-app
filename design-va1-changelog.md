# Design update VA1: change log (mobile app)

Purpose: restyle the app to the client's VA1 design (sent 2026-12-20) **without changing business logic**.
Every entry says what changed, which files, why, and how to undo it. Newest entries at the bottom of each phase.
Client reference screens are kept locally (not in git): `dev/client/va1-design-feedback-2026-12/screenshots/client-app/`.

## Decisions (owner, 2026-12-22)
| # | Decision | Why |
|---|---|---|
| D1 | Mobile app first; dashboard later; client-clarification items after that | Dashboard changes are bigger and partly need client answers |
| D2 | Login, OTP and phone screens: colour theme only, no layout change | Client said a new login design is coming |
| D3 | Home tabs keep our names (Radios, TVs, Channels, Followed); no "Creators" tab | We have no creators category; renaming waits for the client |
| D4 | Keep the follower count, shown small and compact under the heart (e.g. 1.3K); full number on station details | Our feature; the client design has no count, so keep it quiet to keep rows compact |
| D5 | Station row: remove "Details" and "Message" buttons. Tap row = open chat. Tap name = station details. Tap logo = station status if it has an active one (ring shows it), otherwise station details. Chat header tap = station details | Client asked for one clear message action; the logo rule matches the status ring pattern |
| D6 | Add filter tabs: Chats (All / Unread / Favourites), Calls (All / Connected / No answer), Notifications (All / Unread) | Better UX, matches client; filters existing data in the app, no API change |
| D7 | Studio Credits becomes one hub: balance, buy credits, payment history, statements. Home "My Wallet" and More > "Studio Credits" both open it. Buy stays hidden when PAYMENTS_ENABLED=false | Client design groups these; one place for money |
| D8 | Keep our extra features (My Wallet, QR scanner, stickers, camera, statements, payment history) in the new style | System needs; client design simply does not show them |

## Phase 1: foundation (theme tokens, shared widgets)
### 1.1 Colour palette and light default (2026-12-22 13:20 BST)
- **What:** New light palette from the client tokens: text #081526, muted #51667A, lines #D9E6EF, input/surface #F0F6FA, accent text #006E9E, card border #DCEBF4. Primary changes from #00B2FF to the client #00B4F5, and text on primary is now dark (#021320) as in his buttons. New dark palette from the client spec: page #090C0E, surface #171C20, text #F6F8FA, accent #43CAFF. New tokens `accentText`, `chip`, `chipText`, `cardBorder` and `AppColors.ctaGradient` / `AppColors.live` for the later screens. Chat colours: my bubble #00699A and light blue date chips, as in his chat. App bars now use the page colour. Shared defaults for cards (radius 19, thin border), dividers, switches and elevated buttons. The app now starts in **light mode** when the user has not picked a theme; a saved choice is still respected.
- **Files:** `lib/core/theme/app_colors.dart`, `lib/core/theme/app_theme.dart`, `lib/core/theme/chat_style.dart`, `lib/core/controllers/theme_controller.dart`, and 21 hard-coded `0xFF00B2FF` values replaced with `0xFF00B4F5` across screens.
- **Why:** The client design is light-first with a calm blue and thin blue-grey lines; everything else builds on these tokens. A global text-field style was tried and dropped, because 12 fields set their own look and would have changed shape.
- **Undo:** revert this commit.


### 1.2 Shared VA1 pieces: page background, glass surface, pill tabs, status bar (2026-12-22 13:31 BST)
- **What:**
  - New `VaBackground`: his white page with soft blue (top right), pink (bottom left) and orange (right) glows. Dark mode uses faint glows.
  - New `vaGlass()`: a frosted white surface with a white edge and soft shadow, for search, tab strips and round buttons.
  - New `PillTabs`: his tab strip, where the selected tab is a solid #00B4F5 pill with dark text, with an optional count bubble.
  - The status bar is now clear with dark icons in light mode and light icons in dark mode. It was a grey scrim, which looked wrong once Home lost its blue header.
- **Files:** `lib/core/widgets/va_background.dart` (new), `lib/core/widgets/pill_tabs.dart` (new), `lib/main.dart` (status bar style only).
- **Why:** These are reused by Home, Chats, Calls, Notifications and More, so every screen gets the same look from one place.
- **Undo:** revert this commit. The new widgets are only used by the screens changed in 2.x.

### 1.3 Bottom navigation (2026-12-22 13:31 BST)
- **What:** Flat white bar with a thin top line, in place of the rounded dark-tinted bar. The active tab has a light-blue pill behind its icon, a short orange-pink bar on top and a blue label. Labels are now **Home / Chats / Status / Calls / More**, as in his design (were Chat / Call). Chats shows a pink badge with the number of chats that have unread replies, taken from the chat list already loaded in the app.
- **Files:** `lib/features/main/widgets/custom_bottom_nav_bar.dart`.
- **Why:** Client design. Tab order and behaviour are unchanged.
- **Follow-up fix (same day):** the badge first created the chat controller at start-up, which would load chats earlier than before. It now only reads the chat list once it has been loaded, so start-up requests are unchanged.
- **Undo:** revert this commit.

## Phase 2: screens
### 2.1 Station row: one message action, name and logo taps, compact count (2026-12-22 13:23 BST)
- **What:** Rebuilt the shared station row used on Home (Radios, TVs, Channels, Followed) and in Search, following his row card: radius 19, thin blue-grey border, soft shadow, 56 px logo, bold 16 px name with a verified tick, and under it a blue level icon with the show name when live, or "Off air". The "Message" and "Details" buttons are gone. On the right are the heart, with the follower count under it in small grey text (1.3K, 12K, 2.4M), and his light-blue chat tile.
  - Taps: row = open chat (channels open Vote / Challenges as before). Name = station details. Logo = the station's status when it has one, otherwise details. Heart = follow.
  - A status shows as a ring around the logo: orange-pink if not yet seen, grey if seen. The ring comes from the Status tab's existing feed, which Home now loads 2 seconds after opening.
  - The station details page shows the full follower number (12,480) instead of "12.5k".
  - The chat header already opened station details, so no change was needed there.
- **Files:** `lib/core/widgets/broadcast_item_card.dart`, `lib/core/utils/station_status_link.dart` (new), `lib/features/home/screens/home_screen.dart`, `lib/features/station/screens/station_detail_screen.dart`.
- **Why:** Decisions D4 and D5. The client asked for one clear message action, and the chat tile in his design is that action. The tile does the same thing as tapping the row, so it is not a second "Message" button and needs no logic.
  - Only one request was added: the existing status feed is fetched earlier, a single call after a 2-second delay. The rest is layout and taps.
- **Undo:** revert this commit. To drop only the chat tile, delete the last `GestureDetector` in the row.

### 2.2 Home header, search and category tabs (2026-12-22 13:31 BST)
- **What:** The blue header block is gone; Home now sits on the gradient page.
  - Header row: avatar, a large "Hi, Aisha", then a glass "My Wallet" pill (kept, D8), a round QR button (kept, D8) and a round bell. The bell moved here from beside the search box, as in his design, and its unread dot is now his orange dot.
  - Search is a full-width glass pill reading "Search stations or shows". His text says "creators"; we have no creators (D3).
  - The category tabs use the new pill strip. Names stay Radios / TVs / Channels / Followed (D3).
- **Files:** `lib/features/home/screens/widgets/dashboard_content.dart`, `home_header.dart`, `home_search_bar.dart`, `home_categories.dart`.
- **Why:** Client Home design, with decisions D3 and D8.
- **Undo:** revert this commit.

### 2.3 Chats list (2026-12-22 13:33 BST)
- **What:** Chats sits on the gradient page with a large "Chats" title and a round glass search button. The search field it opens is a white pill with a thin border. The tabs already existed (All / Unread / Favourites, D6) and now use the pill strip, with "Unread" showing how many chats have unread replies. Each chat is a row card (radius 19, thin border) instead of a divider list. Unread chats show the time in accent blue and a round blue count. The small avatar in the header was removed, as in his design; the avatar stays on Home.
- **Files:** `lib/features/chat/screens/chat_list_screen.dart`, `lib/features/chat/widgets/chat_list_item.dart`.
- **Why:** Client Chats design. Filtering, search and paging are unchanged.
- **Undo:** revert this commit.

### 2.4 Calls list and filter tabs (2026-12-22 13:33 BST)
- **What:** The tabs change from All / Missed to **All / Connected / No answer** (D6), as swipeable pages in the pill strip. "No answer" carries the count. Connected = answered or completed calls. No answer = missed, declined or cancelled, the same rule the old "Missed" tab used.
  - Each call is a row card: logo, name with tick, then an arrow (blue = connected, pink = not) with the duration, or "No answer" / "Declined" / "Cancelled".
  - The time sits on the right, followed by a round light-blue call-again button.
  - The empty states have new text for each tab. The title is larger, on the gradient page.
- **Files:** `lib/features/call/screens/call_list_screen.dart`, `lib/features/call/controllers/call_history_controller.dart` (one filter value added: `connected`; pages follow the enum order).
- **Why:** D6 and the client Calls design. The filter works on the call list already loaded in the app; there is no new request.
  - His "Quick call" strip and the "+" button are **not** added: they would start calls from a new place, which is new behaviour, not design.
- **Undo:** revert this commit.

### 2.5 Notifications: All / Unread tabs (2026-12-22 13:34 BST)
- **What:** Added the **All / Unread** pill tabs (D6) under the title; Unread shows its count. When a tab has nothing, it reads "You're all caught up". Rows are white cards (radius 19, thin border), and unread ones are tinted light blue. The page uses the gradient background, with a flat app bar on the page colour. "Mark all read" is in accent blue.
- **Files:** `lib/features/notification/screens/notification_screen.dart`.
- **Why:** D6 and client design. Unread filters the notifications already loaded; tapping, marking read and paging work as before.
- **Undo:** revert this commit.

### 2.6 Studio Credits hub (2026-12-22 13:35 BST)
- **What:** A new page, **Studio Credits**, gathers everything about money in one place:
  - A header with a back button and a round history button.
  - A dark-blue balance card with his pink-orange glow, showing "Available balance" and the number of credits. The balance refreshes when the page opens and on pull-down.
  - A pink-orange **Buy credits** button that opens the existing Buy Credits screen. It is shown only when `PAYMENTS_ENABLED=true`; the Play build keeps it hidden.
  - Link cards to **Payment history** (called "Credit history" when payments are off) and **Statements**.
  - Home "My Wallet" and the balance chip inside a chat now open this page instead of the old wallet bottom sheet. More > Studio Credits opens it too (see 2.7).
- **Files:** `lib/features/profile/screens/studio_credits_screen.dart` (new, also holds the shared `vaLinkCard`), `lib/core/routes/app_routes.dart` + `app_pages.dart` (route `/profile/studio-credits`), `lib/features/home/screens/widgets/home_header.dart` (`showWalletSheet` now opens the hub; the sheet UI was removed).
- **Why:** D7 and D8. The client groups balance, top-up and activity on one screen.
  - His "Quick top-up" packs (5 / 10 / 20 credits with UGX prices) and the "1 credit per message" line are **not** copied: they are prices and pricing rules, which come from the server's packages, not from design. Buy still goes to our packages screen.
- **Undo:** revert this commit (Home and chat go back to the wallet sheet).

### 2.7 More menu (2026-12-22 13:36 BST)
- **What:** Rebuilt as his More page: a large "More" title, a profile card (photo, name, "My profile", opens account information), then one card per entry. The entries are **Studio Credits** ("N available", opens the hub), **My challenges**, **Edit profile** (account information), **Settings** (our Preferences screen), **Customer care** and **About**, with a light **Sign out** pill at the bottom. "Logout" now reads "Sign out" in the button and its confirm dialog.
  - "Buy Studio Credits", "Payment/Credit History" and "My Statements" are no longer separate entries; they live inside Studio Credits (D7).
  - Pull-down refreshes the profile and the balance.
- **Files:** `lib/features/profile/screens/profile_screen.dart`.
- **Why:** D7 and the client More design. Every entry opens the same screen as before.
  - His QR button on the profile card is **not** added: we have no personal QR code feature, and that would be new behaviour.
- **Undo:** revert this commit.

### 2.8 Status list (2026-12-22 13:40 BST)
- **What:** Status now follows his page: a large "Status" title on the gradient page (the old centred title and divider are gone), then a **Latest** strip of tall preview tiles. Each tile shows the status picture, or its text on a dark-blue card, with the station logo in a ring at the top and the name and time at the bottom. Below that, **Recent updates** lists one row card per station. Rings are orange-pink while a station has something unseen and grey once all of it is seen; the old ring was blue, or orange for unverified stations. Tapping a tile or a row opens the same viewer as before.
- **Files:** `lib/features/status/screens/status_list_screen.dart`.
- **Why:** Client Status design. It uses the same feed data; no new request.
  - His "⋮" menu is not added: it has no defined action.
- **Undo:** revert this commit.

### 2.9 Chat conversation background (2026-12-22 13:40 BST)
- **What:** In light mode the conversation now sits on his soft blue-grey (#E9F2F7), so the white incoming bubbles and the #00699A sent bubbles (set in 1.1) stand out as they do in his chat. In dark mode it uses the new dark page colour. Header, composer and bubbles keep their current layout; that design was already close to his.
- **Files:** `lib/core/theme/chat_style.dart` (new `background` colour), `lib/features/chat/screens/chat_conversation_screen.dart`.
- **Why:** Client chat design.
- **Undo:** revert this commit.

## Phase 3: test run (2026-12-22 13:43 BST)
Debug APK on the Android emulator (Pixel 7, Android 14) against the **local** backend and database with demo data; production was never contacted. The app `.env` was pointed at the local server for the run and restored afterwards.
- **Demo data added to the local database for this run:** 4 calls for listener Aisha (+256 771001000), split 2 connected and 2 not answered, and 1 text status on Beat FM. One test message, "VA1 design test message", was sent to Beat FM from the app.
- **Checked and working:**
  - Login: onboarding, phone with country picker, OTP. Light colours.
  - Home: tabs, the station row, the status ring on the logo, and the three taps (logo opens the status, name opens station details, row opens the chat). Follow and unfollow with the count under the heart.
  - Search results use the new row.
  - Chats list, with tabs and card rows.
  - Chat: sending a message works and the balance drops 498 → 497. The balance chip opens Studio Credits.
  - Status: the Latest tiles and the rows. Opening a status turns its ring grey.
  - Calls: All 4 / Connected 2 / No answer 2, with the count on the tab.
  - More: profile card, entries and Sign out pill. Studio Credits opens with its balance, Buy, history and Statements, and the Statements link opens.
  - Settings: the dark mode switch. Home, Chats, More and Chat were each checked in both light and dark.
- **Theme-only so far** (new colours through the shared theme, layout unchanged): onboarding/login/OTP/profile completion (D2), station details, search page header and filter chips, account information, preferences, support chat, about, my challenges, polls/challenges screens, payment history, statements, buy credits, call screens.
- **Known gaps / next candidates:** no Inter font, so the app still uses the system font. Adding Inter means bundling the font files, which is a small size cost. The page background only starts below the status bar. Station details and search are not yet in the new card style.


## Phase 4: component audit fixes (pass 2)
Audit: the owner found pass 1 looked like a rough copy. A component-by-component check against the client's own stylesheet (final override values, not the first ones) and full-resolution side-by-side screenshots found about 60 differences; the list is kept locally with the client files (09-component-audit.md). Root causes affected every screen, so they are fixed first (4.1), then each screen.

### 4.1 Foundation: fonts, page background, glass surfaces, line icons, CTA colour, responsive sizing (2026-12-22 14:42 BST)
- **What:**
  - **Fonts:** bundled Inter (text) and Space Grotesk (titles), the client's two fonts, as static TTFs (SIL Open Font License) in `assets/fonts/`. The whole app now uses Inter; app bar titles use Space Grotesk 600, left aligned like his inner screens.
  - **Page background:** pass 1 copied an early, much weaker version of his glows. Now the final values: #F2F8FD base, sky blue #AEEAFF (73%) top right, pink #FFBDD6 (36%) bottom left, peach #FFC18D (28%) right edge, drawn as ellipses sized from the page like his CSS. Dark mode is flat #090C0E, as in his dark theme (pass 1 had faint warm glows).
  - **One background per page:** the main screen now paints the background once behind the status bar, every tab and the nav bar, which removes the white band at the top. `VaScaffold` does the same for inner screens. A screen inside an already painted page does not paint a second background.
  - **Glass surfaces:** `vaGlass` now matches his "pane": white fading 87% to 53% with a light-blue tint, a crisp white edge and a very soft shadow, so the page colour shows through. Dark: #171C20 with #2A3136 edge. No real blur, because blur on every list row costs frames and the gradient behind is already smooth.
  - **Icons:** added the Lucide icon set (`lucide_icons_flutter`), the thin line style his design uses. The nav bar now has his icons (house, two speech bubbles, dashed circle for Status, outlined phone, menu).
  - **Nav bar:** frosted glass bar instead of solid white; dark bar #101417.
  - **Tabs:** his exact strip: labels 13 / weight 500, unselected #455467, selected #00B8F6 pill with #011628 text and a soft blue shadow, counts as plain text ("Unread 3"). Dark selected #20C3FC.
  - **Colours:** main button gradient is now his #B80D60 → #CE2948 → #B94308 (pass 1 used the badge gradient). Added `fireGradient` (markers, badges) and `ringGradient` (status ring). Chat send/mic blue is now #00B4F5 (was iOS blue #0A84FF). Dark cards #171C20 / #2A3136.
  - **Responsive sizing:** sizes still scale with the phone width, now from his 400-wide design (was 375, so pass 1 came out about 7% too big). The scale is capped between 0.85 and 1.12, so small phones stay readable and Pro Max / Ultra phones get a little more room without giant controls. On screens 700+ wide (tablets, unfolded foldables, landscape) the app shows as a centred 600-wide column over a soft backdrop, the same way his own web preview does.
  - New shared helpers: `VaScaffold`, `vaIconTile`, `VaSectionTitle`.
- **Files:** `pubspec.yaml`, `pubspec.lock`, `assets/fonts/*`, `lib/main.dart`, `lib/core/theme/app_theme.dart`, `lib/core/theme/app_colors.dart`, `lib/core/theme/chat_style.dart`, `lib/core/widgets/va_background.dart`, `lib/core/widgets/pill_tabs.dart`, `lib/features/main/screens/main_screen.dart`, `lib/features/main/widgets/custom_bottom_nav_bar.dart`, tab screens (transparent scaffolds): `home_screen.dart`, `chat_list_screen.dart`, `call_list_screen.dart`, `status_list_screen.dart`, `profile_screen.dart`.
- **Why:** Owner review of pass 1: "the colour, the visuals is not matching"; these were the shared causes.
- **Undo:** revert this commit (and run `flutter pub get`).
