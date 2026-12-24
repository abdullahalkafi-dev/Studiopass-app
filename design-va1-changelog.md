# Design update VA1: change log (mobile app)

Purpose: restyle the app to the client's VA1 design (sent 2026-12-20) **without changing business logic**.
Every entry says what changed, which files, why, and how to undo it. Newest entries at the bottom of each phase.
Client reference screens are kept locally (not in git): `dev/client/va1-design-feedback-2026-12/screenshots/client-app/`.

## Decisions (owner, 2026-12-22)
| # | Decision | Why |
|---|---|---|
| D1 | Mobile app first; dashboard later; client-clarification items after that | Dashboard changes are bigger and partly need client answers |
| D2 | Login, OTP and phone screens: colour theme only, no layout change | Client said a new login design is coming |
| D3 | (names replaced on 2026-12-24, see 5.1) Home tabs keep our names (Radios, TVs, Channels, Followed); no "Creators" tab | We have no creators category; renaming waits for the client |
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

Screens 4.2–4.20 were restyled in parallel, each in its own copy of the repo with its own files, then brought onto this branch one commit at a time. Times are local (UTC+6). Each entry's "Undo" means reverting that commit (hash in brackets).

### 4.2 Station row and TV row, Home + Search (2026-12-22 14:49) [582c971]
- **What:**
  - **Card:** opaque white radius 19 → client glass, radius 22, padding 12/10, min height 85.
  - **Logo:** 54 with a 3 px ring: ring gradient when a status is unseen, grey #98A5B8 when seen, none otherwise, then a 2 px page-colour gap. The logo sits on white.
  - **Name:** w700 16 → w600 15, letter-spacing −0.4 (the client's 550 can't be drawn with static fonts; 600 is the nearest).
  - **Now-playing line:** his five small blue level bars + 12 px muted text.
  - **Heart:** Lucide line heart; when liked, filled #FF3973. The compact count under it stays (D4).
  - **Chat button:** 39×40, radius 15, #DEF3FF with a round Lucide chat bubble in ink. Dark: #20353F with a #6ED8FF icon.
  - **TV rows:** a soft blue→pink wash, min height 100, rounded-square logo (radius 16).
  - All taps unchanged (D5).
- **Files:** `lib/core/widgets/broadcast_item_card.dart`
- **Why:** Audit C2–C8: the row was the most visible mismatch.
- **Undo:** revert 582c971.

### 4.3 Home header, search field, spacing (14:49) [4d5e4c5]
- **What:**
  - **Greeting:** avatar 42; "Hi, Name" in Space Grotesk 600 20.
  - **Header buttons:** wallet pill, QR and bell are 38 round glass buttons with Lucide icons (kept per D8). The unread dot is #FF7622.
  - **Search:** radius 14 glass rectangle, 45 high (was a full pill).
  - **Spacing:** page padding 18, 8 between rows.
- **Files:** `home_header.dart`, `home_search_bar.dart`, `dashboard_content.dart` (in `lib/features/home/screens/widgets/`)
- **Why:** Audit C1, B3, B4.
- **Undo:** revert 4d5e4c5.

### 4.4 Search page (14:49) [938eef8]
- **What:**
  - **Header:** page background, Lucide back arrow, left "Search" title.
  - **Search field:** the same glass field as Home.
  - **Filters:** PillTabs (was Material chips).
  - **Results:** the same rows as Home, 8 apart.
  - **Empty state:** Lucide icon.
- **Files:** `lib/features/search/screens/search_screen.dart`
- **Why:** Audit K: his Search uses the Home rows.
- **Undo:** revert 938eef8.

### 4.5 Station profile (14:50) [c183b7f]
- **What:**
  - **Cover:** full-width cover (210 + status bar) with a round glass back button. Stations without a cover image get a navy-to-blue fallback with soft glows and the blurred logo.
  - **Logo and name:** 78 ring logo overlapping the cover; name in Space Grotesk 26; "Radio station · Uganda" line.
  - **Follow:** heart + full follower count pill (D4); tapping it follows or unfollows, as before.
  - **On-air card:** dark card with a LIVE badge, show name and animated orange level bars. Off air shows "Off air · Messages are open".
  - **Message button:** full-width with the client gradient; it still opens the chat.
  - **Followers line:** "N StudioPass followers".
  - **Other sections:** polls, About and channel sections restyled as glass cards with Space Grotesk titles.
  - **Logo tap:** opens the status when the station has one (as on Home), otherwise the full-screen logo.
  - Social profiles and challenges cards are left out: we have no data for them.
- **Files:** `lib/features/station/screens/station_detail_screen.dart`
- **Why:** Audit K: this page was still the old plain layout.
- **Undo:** revert c183b7f.

### 4.6 Chat screen (14:51) [a8e3064]
- **What:**
  - **Header:** one flat glass bar (was three capsules): back arrow, 42 logo, name in Space Grotesk 17 + verified, "● On air · show" in 13 muted text, plain phone icon. Tapping it still opens station details (D5).
  - **Wallpaper:** the client's radio doodle tile, repeated at ~680 px (light: #E9F2F7 under an 84% veil; dark: #070A0C under 91%). Replaces our splash art at 6%.
  - **Own bubbles:** gradient #0273A5 → #06457B (dark #006997 → #00547D).
  - **Station bubbles:** frosted white (dark #20272B).
  - **Bubble shape:** radius 16 with a 4 px corner on the sender's side; text 15.
  - **Day chips:** white chip with a shadow, no side lines.
  - **Credits:** a full-width bar "N credits left … + Top up", opening the wallet as before ("Wallet" when payments are off).
  - **Composer:** round #00B4F5 attach button, borderless grey field with sticker and camera inside (kept, D8), round #00B4F5 mic/send with dark icons.
  - The ⋮ menu is not added: there are no actions for it. "1 per message" is not shown: the app has no per-message price value.
- **Files:** `chat_style.dart`, `chat_conversation_screen.dart`, `chat_bubble.dart`, `chat_input_bar.dart`, `voice_note_player.dart`, `call_card.dart`, `assets/images/chat_doodle_light.png`, `assets/images/chat_doodle_dark.png` (the client's own wallpaper tiles)
- **Why:** Audit E1–E8.
- **Undo:** revert a8e3064.

### 4.7 Status list (14:51) [573a6d2]
- **What:**
  - **Title:** Space Grotesk 28; "Latest" with the gradient bar.
  - **Latest tiles:** 111×164, radius 18, his dark fade, 31 logo with an orange outline when unseen.
  - **Rows:** glass, solid ring #FF7622 (unseen) or #98A5B8 (seen), photo 48, name 16 w500.
  - **Groups:** "Recent updates" and "Viewed updates", as in his layout.
  - The ⋮ and "›" buttons are left out: there are no actions behind them.
- **Files:** `lib/features/status/screens/status_list_screen.dart`
- **Why:** Audit F1–F4.
- **Undo:** revert 573a6d2.

### 4.8 Chats list (14:53) [e6b6920]
- **What:**
  - **Title:** "Chats" in Space Grotesk 30.
  - **Search:** always visible (radius 14 glass; was hidden behind a toggle). Same filtering.
  - **Rows:** glass radius 20, avatar 52, name 17 w500, preview 15.5. The time is accent-coloured when unread; round #00B4F5 unread badge.
  - **New-chat button:** floating #00B4F5 button that opens station search (navigation only).
- **Files:** `chat_list_screen.dart`, `chat_list_item.dart`
- **Why:** Audit D1–D3.
- **Undo:** revert e6b6920.

### 4.9 More page and Studio Credits hub (14:49) [adbdd00]
- **What:**
  - **More:** title in Space Grotesk 28. Profile card: glass, avatar 48, QR round button (opens the existing QR scanner). Rows: glass radius 18, 36 wash icon circle with Lucide icons, label 17 w500, Lucide chevron. Sign out is a light 42-high pill.
  - **Studio Credits:** balance card is now his: navy → royal blue → purple with pink and orange glows and the concentric ring-line pattern. Number in Space Grotesk 46. A "1 credit per message" chip is shown, which is true: each message and sticker costs 1 credit.
  - **Buy credits:** the client's dark magenta gradient, 50 high. Still shown only when payments are on (D7).
- **Files:** `profile_screen.dart`, `studio_credits_screen.dart`, new `lib/features/profile/widgets/va_rows.dart` (shared inner header, round button, row card, empty state)
- **Why:** Audit H1–H3, I1–I2.
- **Undo:** revert adbdd00.

### 4.10 Calls (14:50) [6c49f96]
- **What:**
  - **Header:** title in Space Grotesk 28; refresh as a round glass button.
  - **Rows:** glass, avatar 46, name 17 w500, Lucide arrow (pink for no answer or declined) + "3 min 42 sec" (was "03:42"), short time on the right, 36 wash call button.
  - Quick call and "+" are not added (not decided).
- **Files:** `lib/features/call/screens/call_list_screen.dart`
- **Why:** Audit G1–G2.
- **Undo:** revert 6c49f96.

### 4.11 Notifications (14:51) [252b0d4]
- **What:**
  - **Header:** left title; "Mark all read" on the right (uses the existing `markAllAsRead`, only shown when something is unread).
  - **Rows:** glass, Lucide icon by type in a faint circle, title 17 w500, body 15 muted, "8 min ago", blue unread dot.
  - **Empty state:** Lucide bell.
- **Files:** `lib/features/notification/screens/notification_screen.dart`
- **Why:** Audit J1, J3, A8.
- **Undo:** revert 252b0d4.

### 4.12 Statements (14:51) [685877b]
- **What:**
  - **Header:** inner header "Statements".
  - **List:** glass KPI tiles and rows (were purple/green).
  - **Detail page:** balance-card style header and one glass details card.
- **Files:** `statement_list_screen.dart`, `statement_detail_screen.dart`
- **Why:** Off-brand colours and white headers; same row system as the hub.
- **Undo:** revert 685877b.

### 4.13 Payment / credit history (14:52) [af150a6]
- **What:**
  - **Header:** inner header.
  - **Rows:** glass with Lucide icons and signed amounts (were green/orange Material icons).
- **Files:** `payment_history_screen.dart`
- **Why:** Matches his Recent activity rows.
- **Undo:** revert af150a6.

### 4.14 Settings (14:53) [c9b4c59]
- **What:**
  - **Title:** "Preferences" → "Settings" (his name).
  - **Layout:** one glass card with dark mode and language, and his switch (#0077B5 on).
  - **Done button:** removed; it only went back.
- **Files:** `preferences_screen.dart`
- **Why:** A8, his Settings page.
- **Undo:** revert c9b4c59.

### 4.15 About (14:53) [76d3d8a]
- **What:**
  - **Header:** inner header.
  - **Content:** Space Grotesk headings and one glass card.
  - **Contacts:** platforms and phone numbers as glass rows, plus a Customer care link.
- **Files:** `about_screen.dart`
- **Why:** His About page.
- **Undo:** revert 76d3d8a.

### 4.16 Edit profile (14:54) [8b3d7fe]
- **What:**
  - **Title:** "Account Information" → "Edit profile".
  - **Avatar:** ringed avatar with a camera badge.
  - **Fields:** one glass card.
  - **Save:** "Save changes" gradient pill. Delete account unchanged.
- **Files:** `account_information_screen.dart`
- **Why:** His My profile page; B6.
- **Undo:** revert 8b3d7fe.

### 4.17 Buy credits (packages) (14:55) [0380107]
- **What:**
  - **Header:** inner header.
  - **Banner:** balance-card style.
  - **Packs:** his pack card style; best value gets a blue edge. Our packages and prices are unchanged (D7).
- **Files:** `subscriptions_screen.dart`
- **Why:** Matches his top-up look without his fixed prices.
- **Undo:** revert 0380107.

### 4.18 Customer care chat (14:56) [6828ac2]
- **What:**
  - **Header:** glass chat header with a headphones icon.
  - **Bubbles:** client bubbles.
  - **Footer:** glass composer.
  - **Start-ticket view:** restyled.
- **Files:** `lib/features/support/screens/support_chat_screen.dart`
- **Why:** His Customer care page.
- **Undo:** revert 6828ac2.

### 4.19 Leftover Material blues (14:57) [29816b9]
- **What:** `Colors.blue` and its shades in the challenge and poll screens → brand #00B4F5 / accent #006E9E.
- **Files:** 6 challenge screens and `poll_detail_screen.dart`
- **Why:** Audit B8.
- **Undo:** revert 29816b9.

### 4.20 Fixes found in the emulator test (15:07) [1a6aaf4, 26233b2]
- **What:**
  - **Status-bar icons:** with transparent headers Android guessed "dark" and drew white icons on light pages; the theme now sets them explicitly (dark icons in light mode, light icons in dark mode). The welcome screen gets light icons over its dark artwork.
  - **Call card:** a gap between "Cancelled · refunded" and the time.
  - **Followers text:** "1 StudioPass follower" (singular).
  - **Status rows:** stations without a logo show a radio icon (was a dashed circle that looked like the Status tab icon).
  - **More:** the QR round button's circle is visible.
- **Files:** `app_theme.dart`, `onboarding_screen.dart`, `call_card.dart`, `station_detail_screen.dart`, `status_list_screen.dart`, `va_rows.dart`
- **Why:** Seen on screen during the test run.
- **Undo:** revert those two commits.

## Phase 5: test run, pass 2 (2026-12-22 15:00–15:07)
- **Setup:** debug APK against the local backend (Docker Mongo + Redis, payment and SMS keys blank), Pixel 7 emulator, demo listener Aisha N. The app `.env` was pointed at the local backend for the build and restored afterwards (matches git). Local-only demo data added: 3 notifications.
- **Compared side by side at full resolution with the client screenshots:** Home (Radios, TVs), Chats, chat screen, station profile, Status, Calls, More, Studio Credits, Notifications, Search, Settings; dark mode: Home, Chats, chat screen, More. All now match his colours, glass, fonts, icons and layout closely.
- **Behaviour checked:**
  - **Login:** phone + OTP.
  - **Taps:** tab switching; row tap → chat; name tap → station; chat header → station.
  - **Navigation:** wallet → Studio Credits; bell → Notifications; search typing and filtering; dark mode toggle both ways.
- **Not changed:** login/OTP screens (D2, colours only). Client items with no data or not decided: Quick call strip, Creators tab, fixed top-up prices, social profiles card, challenge cards on the station page, status ⋮ / "›".
- **Tablets:** the layout rule (a centred 600-wide column on screens 700+ wide) is built in 4.1 but was not tested on a tablet emulator.

## Phase 6: remaining items after pass 2 (2026-12-22)
Owner decisions for this phase: Quick call is skipped (same as the existing call buttons). Top-up prices stay ours (the client's are demos). Login stays as it is until the client sends a new version. Screen wording stays as it is. Challenges stay limited to channels of type "challenges"; radio and TV stations keep using quick show polls. Challenges get an optional banner image.

### 4.21 Challenge banner: backend (15:20) [studioPass-backend `cef5e8b`, branch `design/va1-challenge-banner`]
- **What:** optional `coverImage` on challenges, plus `PATCH /challenge/:id/cover-image` (multipart field `coverImage`, resized to 1600x900 WebP and stored in MinIO) and `DELETE /challenge/:id/cover-image`.
- **Files:** `challenge.model.ts`, `challenge.interface.ts`, `challenge.route.ts`, `challenge.controller.ts`
- **Why:** the client's challenge card is built around a photo. There was nowhere to store one.
- **Safety:** same roles and partner ownership check as editing a challenge. Only the uploaded path is saved, so the upload cannot change other fields. Challenges without a banner work as before.
- **Undo:** revert the commit (the field is optional, so existing data is unaffected).

### 4.22 Challenge banner: dashboard (15:30) [dashboard `8653f65`, branch `design/va1-challenge-banner`]
- **What:** "Banner Image (Optional)" field with preview, drag and drop and remove, on Create Challenge and Edit Challenge. On create it uploads after the challenge is saved. On edit, a new image replaces the old one; remove clears it.
- **Files:** `components/challenges/challenge-banner-field.tsx` (new), `channels/challenges/create/page.tsx`, `channels/challenges/[id]/edit/page.tsx`, `features/challenge/challengeApi.ts`
- **Why:** partners need a way to add the banner.
- **Undo:** revert the commit.

### 4.23 Challenge card (15:42) [f6573f7]
- **What:** client promo-style card.
  - Banner photo; when there is none, a magenta-orange gradient with a large faint trophy.
  - Fire-gradient type badge (e.g. "QUIZ · PLAY & WIN"), plus PLAYED and credit-cost chips.
  - Countdown ("Ends in 3h 12m", "Starts in 2d 4h", "Ended"), refreshed every 30 s.
  - Big title, "Station × Sponsor", prize line with trophy, and an "Enter →" pill ("Results" / "Soon" when it can't be played).
  - **Challenge list:** VA background, inner header and pill tabs (All / Active / Upcoming / Past).
  - **Challenge channel page:** live then upcoming cards (up to two), "See all", and a glass row to past results when nothing is live.
- **Files:** `challenge/widgets/va_challenge_card.dart` (new), `challenge/widgets/station_challenges_preview.dart` (new), `challenge_list_screen.dart`, `challenge_model.dart` (`coverImage`), `station_detail_screen.dart`
- **Why:** matches the client's challenge card. Play, paid entry and results flows are unchanged: tapping a card goes through the same code as before.
- **Undo:** revert the commit.

### 4.24 Status: › button and 24-hour note (15:48) [702bccd]
- **What:** round › button beside "Latest". It moves the tile strip two tiles along, goes back to the start at the end, and shows when there are more than three. Footer note "Updates disappear after 24 hours."
- **Files:** `status_list_screen.dart`
- **Why:** in the client's Status design. The ⋮ (status settings) is still left out because that page does not exist (logic, not design).
- **Undo:** revert the commit.

### 4.25 Challenge card fixes from the test (16:00) [64a53dc]
- **What:** prize amounts get a thousands separator ("UGX 50,000"); on the All tab, live challenges come first, then upcoming, then past.
- **Files:** `va_challenge_card.dart`, `challenge_list_screen.dart`
- **Undo:** revert the commit.

## Phase 7: test run, phase 6 items (2026-12-22 15:52–16:02)
- **Setup:** local backend (Docker Mongo + Redis, provider keys blank), dashboard on port 3000, Pixel 7 emulator. The app `.env` pointed at the local backend for the build and was restored afterwards (matches git).
- **MinIO:** its Docker image could not be pulled (Docker Hub and quay.io both refused). The demo banner is served by a small local file server on port 9000 and set on the challenge directly in the local database. The dashboard banner upload needs MinIO, so it was not tried end to end.
- **Local-only demo data:**
  - Channel "Quiz Arena" (type challenges).
  - "Friday Night Music Quiz": live, with banner, sponsor MTN MoMo, prize UGX 50,000.
  - "Fastest Finger Friday": upcoming, no banner, so it shows the gradient.
  - Three more status updates (NBS TV, Studio Channel, Quiz Arena).
- **Checked on screen:**
  - **Challenge channel page:** two cards; banner photo and gradient fallback; countdowns; host × sponsor; prize; Enter / Soon.
  - **See all:** list with pill tabs.
  - **Status:** › appears with four stations and scrolls to the end, then back to the start; the 24-hour note shows.

### 4.26 Sliding tab and bottom-bar highlight (16:10) [ba1aef6]
- **What:**
  - **Tab strips** (Home, Chats, Calls, Notifications, Challenges, Search): the selected pill is now one shape that slides to the new tab (340 ms, ease-out, a slight stretch mid-way), and the label colours cross-fade.
  - **Swipe tracking:** on Home, Chats, Calls and Challenges the pill follows a page swipe with the finger.
  - **Bottom bar:** the orange marker and the icon pill slide between tabs the same way.
- **Files:** `pill_tabs.dart`, `custom_bottom_nav_bar.dart`, `home_categories.dart`, `call_list_screen.dart`, `chat_list_screen.dart`, `challenge_list_screen.dart`
- **Why:** owner feedback: the highlight jumped ("teleported") while the pages below slid.
- **Undo:** revert the commit.

## Phase 8: demo images (2026-12-22, local only)
- **Images:** 15 generated demo images. No text, no real brand logos, all people fictional:
  - 4 station logos (abstract emblems)
  - 4 station covers
  - 2 challenge banners
  - 4 status photos
  - 1 listener avatar
- **Where:** converted to JPEG and served from the local demo media server (stand-in for MinIO, which could not be pulled). Linked in the local database only: station logo/coverImage, challenge coverImage, status media, demo user avatar. Not in any repo; not on production.

### 4.27 Station page: schedule and links (16:33) [114f03b]
- **What:**
  - **Schedule** (radio and TV): day chips Mon–Sun (today first selected, shown as "Today"), each programme with start/end time, description and presenter photo and name; the programme on air now gets an "On air" badge. Times are East Africa Time. Hidden when a station has no programmes.
  - **Links:** website, Facebook and Instagram rows under About. Tapping a row copies the link ("Link copied"); opening it in the browser needs the `url_launcher` package, not added yet.
  - `StationModel` reads `website` and `socialLinks`.
- **Backend (branch `design/va1-station-profile`, d3bb0fc):** `GET /show/station/:stationId/schedule` for listeners; the public station list now includes website and social links.
- **Files:** `station_model.dart`, `station_detail_screen.dart`, `widgets/station_schedule_section.dart` (new)
- **Why:** owner feedback: station profiles looked empty and did not feel like real stations.
- **Undo:** revert the commit (and the backend commit).

### 4.28 Status viewer: pause/play and close (16:35) [03f9eee]
- **What:** the header now matches the client viewer: × close on the left, and a frosted round pause/play button on the right (mute sits next to it for videos). Pause stops both the progress bar and the video; each new update starts playing again. Hold-to-pause, tap left/right, double-tap like and swipe-down close are unchanged.
- **Compared with the client viewer, still different on purpose or for later:** the client has a "Reply to status" field with send button, and a ⋮ menu (Safety). Both need backend support and are not built.
- **Files:** `status_viewer_screen.dart`
- **Why:** owner feedback: the client's pause/play button is better for users.
- **Undo:** revert the commit.

### 4.29 Chat wallpaper redrawn as vectors (16:40) [a1a635a]
- **What:** the doodle tile (an 1100 px picture stretched to about 1800 device pixels, so it looked soft) is replaced by radio/TV line icons drawn in code: mic, headphones, TV, radio tower, music, heart, star, trophy and more. Icons are larger (about 27 px) and sharp on every screen; the pattern is staggered and slightly rotated, like WhatsApp's. Light: soft blue-grey on #E9F2F7; dark: faint white on #070A0C.
- **Files:** `chat_conversation_screen.dart`, `widgets/chat_doodle_wallpaper.dart` (new). The two doodle PNGs stay in assets for now (unused).
- **Why:** owner feedback: the wallpaper was blurry and the icons too small to read.
- **Undo:** revert the commit.

## Phase 9: fuller local data (2026-12-22, local only)
- **Stations:** full descriptions, website and social links (`*.studiopass.demo`), realistic follower counts for all stations; 6 more stations (3 radio, 2 TV, 1 channel).
- **Programmes:** complete weekly line-ups (41 shows) with 10 presenters for every radio and TV station.
- **Activity:** show polls with votes, statuses with realistic captions, view and like counts, and chat threads with station replies for the demo listener.
- **Images:** 21 more generated images (logos, covers, presenter photos, status photos); no text, no real brands, fictional people.
- All records tagged `va1demo: true`. Local database and demo media server only; not in any repo, not on production.

### 4.30 Chat checks after the owner's test (16:52)
- **Voice notes and photos "not sent" (local only):** the local stand-in for storage could only serve files, so every upload failed with "Moved Permanently". App and backend code were fine; production uses real MinIO. Replaced the stand-in with one that also accepts uploads; a locked voice note now uploads and plays.
- **Live waveform while locked:** it already drew real microphone levels; it now redraws on every reading (10 per second) instead of every 250 ms, so it moves smoothly. On the emulator it stays flat because the emulator microphone sends silence. [e1020c8]
- **Sticker preview:** the chat list showed an empty line when the last message was a sticker. Backend (`message.repository.ts`, listener thread list) and app (`chat_controller.dart`) now show "Sticker". [app ec32eed; backend `9fb4be9`, branch `design/va1-station-profile`]
- **Undo:** revert the commits.

## Phase 10: client answers of 2026-12-24
Client answers received 2026-12-24. Build now: what he explained fully. Later: what still has no clear flow (list at the end of this phase).

### 5.1 Tabs renamed, heart stays on the same screen (18:25) [6339485]
- **What:** Home and Search tabs are now **Radio, TV, Channels, Favourites** (were Radios, TVs, Channels, Followed). This replaces decision D3. The empty Favourites tab explains the heart. The heart on a search result now updates that card in place; before, a station found only by search did not change until the next search.
- **Files:** `home_categories.dart`, `dashboard_content.dart`, `home_controller.dart`, `global_search_controller.dart`, `search_screen.dart`
- **Why:** client answer: "Tapping the heart should leave the user on the same screen."
- **Undo:** revert the commit.

### 5.2 Status: report, mute updates, reply (18:26) [8a293f4]
- **What:**
  - New ⋮ menu in the status viewer: **Report status** (reason, optional note) and **Mute updates / Unmute updates**. Muted stations leave the status list and are kept under "Muted updates", each with Unmute. Muting does not touch the chat.
  - New **Reply to status** box. The reply goes to the show on air, in the normal chat, for the normal message price. The box says "Uses 1 credit" before sending (status reply box only; the chat itself still shows no price, owner decision).
  - **Off air:** the box is replaced by "Off air, replies are closed" and the next show time. Nothing is sent and nothing is charged.
  - A lost answer can be retried safely: the same reply is saved and charged once.
  - In the chat, a reply shows which status it answers. Tapping that strip opens the status, or says it is no longer available.
  - The story pauses while the listener types, reports or uses the menu.
- **Files:** `status_viewer_screen.dart`, `status_list_screen.dart`, `status_controller.dart`, `status_reply_bar.dart` (new), `status_sheets.dart` (new), `status_quote_strip.dart` (new), `chat_bubble.dart`, `chat_controller.dart`, `station_status_link.dart`, models, `app_time.dart`
- **Backend:** branch `design/va4-backend`, `0f4a325`. The app needs this backend version first.
- **Tests:** `test/status_interactions_test.dart` (14 tests).
- **Why:** client answer 7. This finishes the items left open in 4.28.
- **Undo:** revert the commit.

### 5.3 Found and fixed while testing on the phone (19:41) [b4886d0]
- **Reply box closed its own keyboard:** the first tap opened the keyboard for a moment, then it closed. The dark layer behind the box was added on focus, which rebuilt the box. The layer is now always there and only changes its opacity.
- **Chats tab broke after a status reply:** if Chats had not been opened yet, the reply created the chat controller inside the status page and it was removed with that page. The Chats, Status and Calls controllers can now be created again. The same could happen after opening the wallet or a call first.
- **Report sheet in dark mode:** the note field had no visible edge; it has a thin line now.
- **Checked on the phone (local server):** four tabs, heart, status list, viewer menu, report, mute and unmute, reply (1 credit, quoted in the chat), dark mode.
- **Tests:** `test/status_viewer_test.dart`, `test/tab_controllers_test.dart` (both fail without the fix).
- **Files:** `status_viewer_screen.dart`, `status_sheets.dart`, `main_binding.dart`
- **Undo:** revert the commit.

### Later: needs more details from the client
| Item | Why it waits |
|---|---|
| Creators tab and creator profiles | No clear flow yet: who creates them, how they differ from channels, how existing accounts move over |
| KaTip | Depends on Creators; we also need a KaTip test link and a check that its page opens inside the app |
| Google sign-in, code by WhatsApp | Needs provider accounts and keys |
| Cloudflare Turnstile (staff login) | Needs keys, planned for the meeting |
| TV connection | Client asked to wait for his instructions |
