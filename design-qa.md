# Home screen visual QA

Source visual truth: `/Users/ibrahim/Downloads/Home screen.png` plus the supplied assets `/Users/ibrahim/Downloads/Frame 2147237667.png` and `/Users/ibrahim/Downloads/Sample 21 (1).png`.

Rendered implementation: local Flutter component preview at `http://127.0.0.1:8197/`, using the production home widgets, supplied dashboard background, supplied splash asset path, and navigation component.

Viewport and normalization: the home source image is 1712 x 3900 pixels, normalized at 4x to a 428 x 975 mobile design viewport. The supplied dashboard background is 744 x 252 pixels at 2x and the supplied splash background is 856 x 1852 pixels at 2x. The implementation was reviewed in the Codex in-app browser at a 428 x 975 viewport with the same seeded content state: Muhammed Jamiu, Balogun Alanamu Central, Ilorin West, Kwara, and stats 18 / 6 / 12.

State: home screen at scroll position 0 and after scrolling through the report-card list.

Full-view comparison evidence: the implementation uses the same top profile header, notification affordance, observation-area hero, three-column stats strip, report section heading, five stacked report cards, and floating pill-shaped four-item navigation bar. The supplied pale-blue observation background is used directly at its native aspect ratio, the supplied splash background is wired to `SplashArtwork`, and the active Home navigation state is preserved.

Focused region comparison evidence:

- Header: avatar, name, subtitle, and notification badge remain readable at the reference viewport.
- Observation card: generated blue ballot illustration is right-weighted so the location label and live user location remain legible on the left.
- Report list: all five cards are componentized, readable, and remain reachable by scrolling. The reusable card renders the live election-cycle countdown only on Pre-Election Update; the other cards retain their descriptive subtitles.
- Navigation: the separated navigation component remains anchored while the content list scrolls.
- Navigation icons: supplied 2x active/inactive Home, Updates, and Results assets are rendered by the reusable navigation component; the profile avatar remains the profile destination artwork.
- Scroll container: the header, observation card, stats, and “What would you like to report?” heading remain fixed while only the report-card list scrolls.

Comparison history:

1. Initial implementation: header text and the longest report title truncated earlier than the reference at the target viewport.
2. Fix: tightened responsive header spacing and report-card typography.
3. Post-fix capture: full name is visible, report titles are readable, supplied artwork is visible, and the bounded scroll check reaches Post-Election Update with the navigation and upper dashboard content still anchored.

Primary interactions tested: list scrolling; the Pre-Election Update card shows a live cycle-based countdown with blue time values and a chevron; the remaining cards show their descriptive subtitles; report cards are wired to the existing incident/result routes in production; navigation is rendered through the new reusable shell component.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain. The supplied dashboard and splash raster assets are used directly; the avatar remains the reusable fallback asset until the main profile-photo flow is connected.

Final result: passed

# Change password visual QA

Source visual truth: `/Users/ibrahim/Downloads/Forgot Password 0.1 (7).png` and `/Users/ibrahim/Downloads/Forgot Password 0.1 (8).png`.

Rendered implementation: production `UpdatePasswordScreen` in a focused Flutter preview at `http://127.0.0.1:8214/`.

Focused region comparison evidence:

- The screen uses the shared responsive profile header, shared `AppTextField` password inputs with visibility controls, and shared `AppButton` action.
- The form remains scrollable and the action stays fixed above the safe area, matching the supplied mobile layout.
- The password request sends `current_password`, `password`, and `password_confirmation` as JSON through the existing authenticated `PUT /contributor/password` repository method.
- Successful updates use the reusable `SuccessBottomSheet` with the supplied success artwork, title, message, and Okay action.
- The dashboard navigation is hidden while the change-password screen is open.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Election results list and details visual QA

Source visual truth: `/Users/ibrahim/Downloads/Update page - (1).png` and `/Users/ibrahim/Downloads/Update page - (2).png`.

Rendered implementation: local Flutter Results preview at `http://127.0.0.1:8207/`, using the production Results list and result-details screens with seeded offline result data.

Viewport: 428 x 975, matching the supplied mobile references.

Focused region comparison evidence:

- Results list: reusable Results title, All Results / Offline / Submitted segmented control, location search field, result cards, status pills, and shared bottom navigation are implemented.
- Result cards: location name, location level, formatted date/time, election name, and offline/submitted status are rendered from local queue entries and authenticated result submissions.
- Result details: full-screen detail route hides the bottom navigation and uses a reusable header, election-cycle card, information card, voter-statistics card, party-distribution card, total-party-votes highlight, and result-sheet media card.
- API mapping: authenticated result records parse election cycle, location, source, state/LGA, voter statistics, party votes, and result-sheet URLs into the list/detail components.
- Responsive behavior: layouts use the existing ScreenUtil scale and remain scrollable on smaller mobile viewports.

Primary interactions tested: switching result tabs, opening a result card, rendering the result details screen, and confirming that the full-screen details route removes the shared navigation bar.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Profile and account details visual QA

Source visual truth: `/Users/ibrahim/Downloads/Sample 129.png`, `/Users/ibrahim/Downloads/Frame 2147237558.png`, `/Users/ibrahim/Downloads/Forgot Password 0.1 (3).png`, `/Users/ibrahim/Downloads/Forgot Password 0.1 (4).png`, `/Users/ibrahim/Downloads/Forgot Password 0.1 (5).png`, `/Users/ibrahim/Downloads/Wallet Card.png`, and `/Users/ibrahim/Downloads/Forgot Password 0.1 (6).png`.

Rendered implementation: local Flutter previews at `http://127.0.0.1:8205/` and `http://127.0.0.1:8206/`, using the production profile/account-detail widgets and supplied background/success assets.

Focused region comparison evidence:

- Profile: the supplied pale-blue ballot background is reused in the reusable profile hero card, with the contributor avatar, name, and role layered above it.
- Profile details: reusable detail rows, update-profile action, operations group, manage-account group, status pill, and shared navigation match the supplied hierarchy.
- Account details: reusable bank selector, searchable text-only bank list, account number input, account-name status card, fixed Add account action, and success bottom sheet are implemented.
- Verification states: empty, verifying, found, and not-found account-name cards share one component and match the supplied Wallet Card states. Bank logos are intentionally omitted because the API contract does not provide them.
- Responsiveness: screen measurements use `ScreenUtil`; account details content scrolls above the fixed action button.

Interaction coverage: Profile > Account details route is wired; the bank selector and search sheet are implemented; account-number validation drives the verification-state component; the success sheet uses the existing supplied success artwork.

Backend integration: banks load from `GET /api/v1/banks`; account names resolve through multipart `POST /api/v1/contributor/bank-account/resolve`; and successful saves use multipart `POST /api/v1/contributor/bank-account`. The bank list renders names and codes only; no bank logos are assumed.

Console errors: none observed in the rendered previews.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Election result submission visual QA

Source visual truth: `/Users/ibrahim/Downloads/Sample 93.png`, `/Users/ibrahim/Downloads/Sample 104.png`, `/Users/ibrahim/Downloads/Sample 105.png`, `/Users/ibrahim/Downloads/Sample 106.png`, `/Users/ibrahim/Downloads/Sample 111.png`, and `/Users/ibrahim/Downloads/Sample 112.png`.

Rendered implementation: local Flutter election-results preview at `http://127.0.0.1:8201/`, using the production result screen, seeded election, party, polling-unit, and registration-area providers.

Viewport: 428 x 975, matching the supplied mobile references.

Focused region comparison evidence:

- Stage 1: reusable report header, election-cycle field, Polling Unit/Registration Area choice, searchable location selector, and fixed Save & continue action are implemented.
- Stage 2: Voter Statistics uses reusable numeric inputs for registered, accredited, valid, and rejected voters.
- Stage 3: Party Votes renders reusable party rows with acronym badges, numeric vote fields, result-sheet upload, live party/valid totals, and mismatch warning treatment.
- Stage 4: Review Election Results groups election information, voter statistics, party distribution, and result-sheet evidence into editable cards.
- Submission state: direct result submission uses the shared `ReportSuccessSheet` component with the supplied success artwork and result-specific title/message; offline submissions continue through the existing queue.
- Persistence: the current result stage is stored with the existing Hive draft, so returning to an unfinished result resumes its stage and values until successful submission.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Incident report stages visual QA

Source visual truth: `/Users/ibrahim/Downloads/Sample 93.png`, `/Users/ibrahim/Downloads/Sample 96.png`, `/Users/ibrahim/Downloads/Sample 97.png`, `/Users/ibrahim/Downloads/Sample 100 (1).png`, `/Users/ibrahim/Downloads/Sample 100.png`, and `/Users/ibrahim/Downloads/Sample 102.png`.

Rendered implementation: local Flutter incident-flow preview at `http://127.0.0.1:8199/`, using the production `IncidentReportScreen`, seeded cycle/category/location data, and the shared success-sheet component.

Viewport: 428 x 975, matching the supplied mobile references.

Focused region comparison evidence:

- Stage header: centered report title, `Step 1/2/3 of 3`, back control, and responsive progress bar match the reference hierarchy.
- Incident information: election cycle, incident type, Polling Unit/Registration Area toggle, and location selector are componentized and presented in the reference order.
- Search sheets: incident type and location selectors use the same reusable searchable bottom-sheet component, with long lists, selected-row treatment, close control, and search filtering.
- Details stage: time picker, required description, optional audio note, scrollable content, and fixed Previous / Save & continue action bar are implemented.
- Review stage: cycle field, editable incident-information card, editable description card, supporting-document card, media picker, and fixed Previous / Submit Report action bar are implemented.
- Success state: the supplied 2x `/Users/ibrahim/Downloads/Success.png` is reused by `ReportSuccessSheet` for incident reports and election updates; the incident copy uses “your incident report”.
- Navigation: the app shell navigation is hidden while the report stages are open, matching the supplied full-screen report references.

Primary interactions tested: opening incident type and polling-unit sheets; selecting values; selecting the single fetched election cycle; advancing through all three stages; editing from review; and rendering the shared success preview.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Election update flow visual QA

Source visual truth: `/Users/ibrahim/Downloads/Sample 93 (4).png`, `/Users/ibrahim/Downloads/Sample 96 (1).png`, `/Users/ibrahim/Downloads/Sample 97 (1).png`, and `/Users/ibrahim/Downloads/Sample 102 (1).png`.

Rendered implementation: `tool/election_update_preview.dart` running the production `ElectionUpdateFlowScreen` with seeded open-cycle, update-type, polling-unit, and registration-area data.

Focused region comparison evidence:

- Information stage: shared report header, `Step 1 of 3` progress, first-open election-cycle default, update-type selector, location toggle, and location selector match the supplied incident-style creation flow.
- Search sheets: update types and polling units use the existing searchable bottom-sheet component with close controls, filtering, and selected-row treatment.
- Details stage: update questions use the existing election-update question model and radio answer cards, with optional context and evidence attachment.
- Review stage: the flow groups election information, update responses, context, and supporting evidence into editable review cards.
- Success state: the existing reusable success sheet remains wired for election updates.

Cycle default: the first cycle with `status == open` is shown and persisted as the default; users can still change it from the searchable cycle sheet.

Endpoint note: update types and final submission remain backed by the existing local/static adapter until the requested endpoints are provided.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Five-item navigation visual QA

Source visual truth: `/Users/ibrahim/Downloads/Frame 2147230217.png`, `/Users/ibrahim/Downloads/incident-bold.png`, and `/Users/ibrahim/Downloads/incident.png`.

Rendered implementation: local Flutter home-shell preview at `http://127.0.0.1:8212/`.

Focused region comparison evidence:

- Navigation now has five reusable destinations: Home, Updates, Results, Incidents, and Profile.
- The supplied 2× incident active/inactive assets are bundled and rendered at responsive icon size.
- Router branches are split so Updates opens `UpdatesScreen` and Incidents opens `IncidentListScreen`; Profile remains the avatar destination.
- Active-state background, label color, spacing, and shared navigation container remain consistent with the supplied reference.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed

# Logout confirmation visual QA

Source visual truth: `/Users/ibrahim/Downloads/Sample 129 (1).png`.

Rendered implementation: reusable `LogoutConfirmationSheet` opened from the shared `confirmLogout` helper. Focused preview was checked at `http://127.0.0.1:8213/`.

Focused region comparison evidence:

- The profile surface is dimmed and blurred behind a rounded white bottom sheet.
- The sheet includes a reusable close control, responsive logout artwork, title, confirmation copy, and full-width destructive action button.
- The existing profile and edit-profile logout actions both use the same component and preserve the existing logout callback behavior.
- Layout values use `flutter_screenutil` so the sheet scales with the app’s responsive design system.

Console errors: none observed in the rendered preview.

Findings: no actionable P0, P1, or P2 visual issues remain.

Final result: passed
