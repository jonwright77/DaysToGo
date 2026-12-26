# 01_CURRENT_STATE.md

## Project Overview

- **Targets & Schemes**: The project has three targets: `DaysToGo` (main app), `DaysToGoTests` (unit tests), and `DaysToGoUITests` (UI tests). A new **`DaysToGoKit` framework** has been added to share code between the main app and its extensions. Standard schemes for each target are assumed.
- **Swift/SwiftUI Versions**: The `.xcodeproj` file specifies `SWIFT_VERSION = 5.0`, but the use of modern APIs like `@Environment(\.dismiss)` and `async/await` suggests a Swift 5.5+ environment. The deployment target is iOS 17.0 (some features, such as the zoom transition to the expanded map and the hinge-aware split, need iOS 18 or 27.1 and fall back gracefully). The codebase is **Swift 6 concurrency-compliant**, with proper MainActor isolation and no data race warnings.
- **Third-Party Dependencies**: There are no third-party dependencies evident from the project structure or `project.pbxproj` file.
- **App Architecture**: The architecture has been refactored to a clean **MVVM (Model-View-ViewModel)** pattern with Dependency Injection.
    - **ViewModels**: `ReminderListViewModel` splits reminders into future and past lists and builds the single timeline (`timeline`: month labels, past reminders, the Today marker, upcoming reminders). `ReminderDetailViewModel` manages state for the detail view.
    - **Services**: Service protocols (`PhotoFetching`, `CalendarFetching`, `ReminderStoring`, `NewsSummaryFetching`, `LocationFetching`) are defined in `DaysToGoKit/Protocols.swift` with comprehensive documentation. Concrete services (`PhotoService`, `CalendarService`, `ReminderStore`, `DeepSeekNewsService`, `LocationService`) implement these protocols. `GeoPhotoService` loads geotagged photos for the expanded map, and `NewsSourceService` finds the headlines that DeepSeek summarises.
    - **Dependency Injection**: A centralized `ServiceContainer` class manages all service dependencies. Services can be injected via the container's shared instance or through custom instances for testing. ViewModels provide convenience initializers that use the service container by default.
- **Data Model & Persistence**:
    - The primary data models are the `Reminder`, `CalendarEventViewModel`, `NewsSummary`, `UserProfile`, and `LocationPoint` structs.
    - The `Reminder` model includes a `modifiedAt` timestamp property used for conflict resolution during sync operations, and an optional `endDate` for multi-day reminders such as holidays (`nil` for a single day; synced to CloudKit as `endDate`). Helpers in `DaysToGoKit/Reminder.swift` (`isMultiDay`, `dayCount`, `days`, `elapsedDays`, `isInProgress`, `currentDayNumber`, `isPast`, `dateRangeText`, `shifted(byYears:)`) drive the list, detail and widget.
    - The `NewsSummary` model stores an AI news digest for one day and country: a list of items (headline, summary, local/world scope, cited source IDs), the cited sources (title, URL, outlet), an optional note, generation date and model. Summaries are cached on device in `Application Support/NewsSummaries-v2.json`.
    - The `UserProfile` model stores user's firstName, surname, and country, with helper properties (fullName, greeting) for personalization.
    - The `LocationPoint` model stores latitude, longitude, timestamp, and accuracy data for location history tracking. Points are stored on device only (not in iCloud), one JSON file per day in the App Group container (`Locations/yyyy-MM-dd.json`) by `LocationDayStore`.
    - **Persistence is handled by a hybrid approach**: Reminders are saved immediately to a local JSON file within a **shared App Group container** for quick access and offline support. These local changes are then asynchronously synchronized with **CloudKit** for iCloud synchronization across devices.
    - **CloudKit Sync Strategy**: Reminders are stored in the user's **private** CloudKit database (earlier builds used the public database; see December 2026 notes). The merge compares local and cloud reminders by modification timestamp and keeps the newer one. `ReminderStore` remembers which reminders are known to be in iCloud (`privateSyncedReminderIDs`): one missing from a fetch was deleted on another device and is removed locally instead of being uploaded again. Local deletes are kept in `privatePendingDeletionReminderIDs` until iCloud confirms them, so an offline delete isn't undone by the next fetch. Saves use `modifyRecords(savePolicy: .allKeys)` so edits overwrite the server copy. Fetches read every page of results. After each fetch, notifications are rescheduled for all reminders so changes from other devices apply here.
    - **Sync State Tracking**: `ReminderStore` publishes a `syncState` property (synced, syncing, offline, error) that tracks the current CloudKit synchronization status, providing visibility into network connectivity and sync issues.
    - **User Profile Management**: `UserProfileStore` manages user profile data (firstName, surname, country) via UserDefaults, with automatic persistence and onboarding status tracking.
    - **News Preferences**: `NewsPreferences` (in `DeepSeekNewsService.swift`) stores the number of stories in the news digest (3–15, default 6) and the user's free-text interests (up to 500 characters) in UserDefaults (`newsStoryCount`, `newsInterests`).
    - **Display Preferences**: `ReminderDisplayPreferences` manages user preferences for which data types are visible in reminder details (Photos, Calendar Events, News on This Day, Location). Preferences are stored in UserDefaults and default to all enabled.
    - Calendar preferences are stored in `UserDefaults` by `CalendarPreferences`.
    - All app-wide constants (App Group ID, widget kind, notification names) are centralized in `DaysToGoKit/Constants.swift`.

## Features Implemented vs. Intended

- **Implemented**:
    - **Onboarding Flow**: First-time users see a beautiful 3-page onboarding experience that collects firstName, surname, and country via structured inputs. Page 2 features separate text fields for first name (required) and surname (optional). Page 3 provides a wheel-style country picker with 40+ countries sorted alphabetically. The onboarding uses a full-screen modal with smooth page transitions, validation, and proper completion tracking.
    - **User Profile Management**: Users can view and edit their profile (firstName, surname, country) through Settings → Profile. The profile form includes separate name fields and a country picker matching the onboarding experience. Profile data is persisted via UserDefaults and displayed throughout the app for personalization (fullName in Settings menu, firstName in greetings).
    - **One Timeline**: The main list is a single scrolling timeline (this replaced the Reminders/History segmented control in December 2026). Past reminders (whose last day has passed) are at the top in date order, then a "Today" marker, then upcoming reminders and trips in progress, soonest first. The list opens on Today; scroll up for the past, and a floating "Today" button scrolls back. Month labels divide the timeline, and a rail down the left marks single days with a dot and trips with a bar in the reminder's colour. If there are no reminders at all an empty state is shown; if nothing is upcoming, the Today marker says so.
    - **iCloud Sync**: Reminders are automatically synced across devices using CloudKit.
    - **Pull-to-Refresh**: Users can manually refresh the reminder list by pulling down, triggering a CloudKit sync with visual feedback.
    - **Home Screen Widget**: A widget is available to show upcoming reminders (a multi-day reminder in progress shows "Day N of M"), fetching data from the **shared App Group container** for fast, offline-capable display. The widget includes data freshness validation and warns when data is stale (over 1 hour old).
    - **CRUD for Reminders**: Users can create, view, edit, and delete reminders. Swipe left on a tile to delete it: the reminder is hidden at once and an "Undo" toast is shown for 5 seconds before the delete is committed (`ReminderListViewModel.pendingDeletion`; committed early when the app goes to the background). In the detail view, Edit and Delete are in the toolbar and Delete asks for confirmation. Deletes reach CloudKit using a record ID derived from the reminder's id, and are retried until confirmed.
    - **Reminder List**: `ReminderListView` displays reminders in a full-width list, sorted by date.
    - **Reminder Detail ("Then & Now")**: `ReminderDetailView` has two panels. **Now** (`NowCard`) is a card in the reminder's colour with the title, dates and a large rounded countdown that counts up on appear ("64 days to go", "17 days ago", "Day 2 of 4", "Today"), plus a `TimeMirror` timeline for upcoming reminders (Then ── N days ── Today ── N days ── Event) and the description. **Then** shows the reflection date with how it was chosen ("64 days ago: as far back as Wedding is ahead", "The day itself"), the day flipper for multi-day reminders, and the day's photos, calendar, news and map. Folded, Now sits above Then; on a wide window they sit side by side (via `DualScreenLayout`). Sections share one header style (`SectionHeader`); sections with nothing to show collapse into one summary line. Photos load at full resolution in an adaptive grid and open in `ZoomablePhotoView` (pinch, double-tap, pan).
    - **Countdown Calculation**: The `Reminder` model includes a `daysRemaining` computed property.
    - **Past-Date Logic**: A `reflectionDate` computed property calculates the date in the past corresponding to the "days remaining" count.
    - **Smart Date Selection**: `ReminderDetailViewModel` uses different dates based on reminder status - for future/today reminders (Reminders view), it uses the reflection date to show corresponding past data; for past reminders (History view), it uses the actual reminder date to show what happened on that day.
    - **Multi-Day Reminders (Holidays)**: A reminder can cover a date range ("Multiple days" toggle with an end date in the add/edit form). Before it starts it counts down to the first day exactly like a single-day reminder. While in progress it stays in Reminders as "Day N of M" (with a "Happening now" badge); once the last day passes it moves to History ("8 days · ended 3 days ago"). For trips that have started or finished, the detail view shows a day flipper (‹ › arrows, a strip of day chips, or swiping left/right on the page): `ReminderDetailViewModel.browsableDays` lists the elapsed days, `selectedDayIndex` picks one, and photos, calendar events, news and the map load for that day. Results from a day the user has flipped away from are discarded. Finished trips open on day 1, trips in progress open on today. Annual repeats move the whole range and keep its length.
    - **Photo Fetching**: `PhotoService` fetches images from the user's photo library for the appropriate date (reflection date for future events, reminder date for past events).
    - **Calendar Fetching**: `CalendarService` fetches calendar events for the appropriate date (reflection date for future events, reminder date for past events).
    - **News on This Day**: For each reminder's data date, `NewsSourceService` finds real stories published that day: headlines from outlets in the user's profile country via the GDELT DOC API (2017 onwards, FIPS country filter, no key) world news from Wikipedia's `Portal:Current events/<date>` page (each cited bullet becomes a source), and, if the user has typed interests, stories found by searching Google News (RSS search with `after:`/`before:` dates, edition for the profile country) for each interest. DeepSeek turns the interests text into 1–4 short search terms once (saved in UserDefaults `newsInterestQueries` until the interests change). GDELT is retried up to four times because it often refuses the first requests. `DeepSeekNewsService` sends the numbered headlines to DeepSeek (`deepseek-chat`, JSON mode) with instructions to use only those headlines, lead with the user's country, then add major world stories. The user chooses how many stories the digest has and can describe their interests (Settings → DeepSeek → News Digest). Headlines found for the interests are labelled INTEREST in the prompt, and about a third of the digest is kept for them (match results first for sports teams); no stories are invented. The result is cached per day + country + settings (changing the settings produces a fresh digest) so the API is only called once; a refresh button forces a new summary. Each story card links to its source articles.
    - **Location Tracking**: `LocationService` tracks location changes in the background using CoreLocation, building a detailed history of user movements over time. Uses continuous location updates with 20-meter distance filter for detailed tracking, automatically records the first location of each day, and filters poor accuracy locations (except for daily first entries). `LocationDayStore` keeps one file per day, buffers new points and writes them every 25 points, every minute, or when the app goes to the background, and deletes days older than 90. `fetchLocations` returns up to 1000 points for a day, thinned evenly across the whole day (keeping the first and last).
    - **Map**: The detail view shows a map card with the day's route, start/end pins, distance and time span. Tapping it opens `ExpandedMapView` full screen (zoom transition on iOS 18+): map styles (standard, satellite, hybrid), compass, scale and 3D pitch, a "show whole day" button, and a timeline that scrubs or plays back through the day (~20 seconds) showing the time, nearby place name (reverse geocoding) and Look Around when available. At most ~80 route dots are drawn; the timeline covers every point. On a wide window (iPhone Duo unfolded) the day's geotagged photos appear as map pins and in a gallery beside the map; selecting a photo flies to it and moves the timeline, and scrubbing highlights the photo taken nearest that time.
    - **Settings Menu**: A hierarchical `SettingsView` with organized sections for Personal (Profile), Data Sources (Display Options, Calendars) and AI (DeepSeek API key — stored in the Keychain, validated against the API; News Digest story count and interests; a control to clear stored summaries), plus an About section with app version, developer information (Jon Wright), and technology stack (SwiftUI & CloudKit). Display Options allow users to toggle visibility of Photos, Calendar Events, News on This Day, and Location sections in reminder details.
    - **Customizable Reminder Appearance**: Reminders can now have an optional description and a customizable background color selected from 12 pastel options displayed in a 2×6 grid layout.
    - **Splash Screen**: A custom splash screen is displayed on app launch.
- **Gaps & TODOs**: 
    - The UI test target (`DaysToGoUITests`) contains only boilerplate code.

## Code Quality & Structure

- **File/Folder Structure**: The project structure has been improved with the addition of `Models`, `ViewModels`, and `Services` directories, providing better organization. Shared code (like `Reminder`, `PastelColor`, `Constants`, and `Protocols`) is now located in the `DaysToGoKit` framework. The `Models` directory in the main app now only contains app-specific ViewModels like `CalendarEventViewModel`.
- **Naming Conventions**: Naming generally follows Swift standard conventions. File names match their contained types (e.g., `PhotoService.swift` contains `PhotoService` class).
- **Separation of Concerns**: The MVVM architecture enforces a strong separation of concerns. Views are now primarily responsible for layout and user interaction, while business logic resides in the ViewModels. Reusable UI components like `ReminderFormView` eliminate code duplication between Add and Edit views.
- **State Management**: The app uses a combination of `@StateObject`, `@ObservedObject`, `@EnvironmentObject`, and `@State` for managing state. `ReminderStore` explicitly conforms to `ObservableObject` and is marked with `@MainActor` to ensure all UI updates happen consistently on the main thread. All reminder change notifications are centralized in a single `notifyChanges()` method.
- **Concurrency & Thread Safety**: The codebase is fully Swift 6 concurrency-compliant with proper actor isolation:
    - `ReminderStoring` protocol is marked `@MainActor` ensuring all conforming types are properly isolated
    - Service initializers use optional parameters with nil defaults to avoid actor-crossing in default parameter values
    - `ReminderStore.init()` is `nonisolated` with MainActor work properly isolated in Task blocks
    - All mock services for testing are also properly MainActor-isolated
- **Error Handling & Logging**: A formal error handling strategy has been implemented. The app uses an enhanced `AppError` type with 5 specific error cases (`permissionDenied`, `networkUnavailable`, `cloudKitError`, `dataCorruption`, `underlying`) and smart computed properties (`shouldRetry`, `shouldShowSettingsButton`) for intelligent error handling. All logging now uses **OSLog** with structured, categorized loggers (`AppLogger.cloudKit`, `AppLogger.photos`, `AppLogger.calendar`, etc.) defined in `Services/Logger.swift`. Error alerts now display context-appropriate messages using `recoverySuggestion` and conditionally show the "Open Settings" button only when relevant. Race conditions in concurrent error handling have been resolved to prevent alert loops.
- **Constants Management**: All hardcoded strings (App Group ID, widget kind, notification names, file names) have been extracted to `DaysToGoKit/Constants.swift` for centralized management and type safety. Animation timing values are also centralized in the `AnimationTiming` enum.
- **Protocol Organization**: All service protocols are consolidated in `DaysToGoKit/Protocols.swift` with comprehensive documentation, making them easily discoverable and reusable across targets.
- **Dependency Management**: The `ServiceContainer` class provides centralized dependency injection, managing all service instances with support for both production (shared singleton) and testing (custom instances) scenarios.
- **Reusable Extensions**: The codebase includes helpful extensions like `BindingExtensions.swift` which provides the `.isPresent` computed property for Optional bindings, enabling cleaner alert presentation code with proper nil-checking using Mirror reflection.
- **Performance Optimizations**: ViewModels implement intelligent caching (e.g., `cachedReflectionDate`, `cachedCalendarIDs`) to prevent redundant API calls when data hasn't changed. Photo fetching is consistently ordered by creation date without shuffling.
- **Test Coverage**: Unit test coverage has been established. There are tests for the `Reminder` model's date logic, the `ReminderListViewModel` and `ReminderDetailViewModel` (using mock services), and `LocationDayStore` (`DaysToGoTests/ServiceTests/LocationDayStoreTests.swift`). **Note:** the test target currently fails to compile (`ReminderDetailViewModelTests.swift` can't find `Reminder`, likely a missing `import DaysToGoKit`), so these tests don't run until that is fixed.

## UX/UI Snapshot

- **SwiftUI Patterns**: The app uses standard SwiftUI components like `NavigationView`, `NavigationStack`, `LazyVStack`, `Form`, and presents modal sheets for adding/editing reminders. Sheet-presented views (AddReminderView, EditReminderView, SettingsView) properly use NavigationStack to provide navigation context for toolbar buttons.
- **Layout & Components**: `ReminderTile` has three sizes chosen by `ReminderListView.tileStyle(for:)`: a large "Next up" hero tile for the nearest upcoming reminder, regular tiles for reminders within a week (or in progress, or past), and compact tiles for ones further away (past reminders on the timeline use regular tiles). Each tile shows the title and date on the left and a large rounded count on the right (`CountdownParts`, shared with the Now card), on a soft gradient of the reminder's pastel colour. Small badges ("Happening now", "Tomorrow", "This week") replace the old coloured urgency borders. History tiles use a photo from the reminder's day(s) as the background (`TilePhotoLoader`: a favourite if there is one, only when Photos access is already granted), with white text over a darkened photo. The single-screen list uses `NavigationStack` with `navigationDestination`, so tiles have no disclosure chevrons. `ReminderFormView` provides a shared, reusable form component used by both Add and Edit views.
- **UI Polish**: Loading indicators (`ProgressView`) are now displayed during asynchronous data fetching in `ReminderDetailView`. Empty states for photos and calendar events have been improved with more engaging visuals and descriptive text. The widget uses the `containerBackground` API with the same gradient as the tiles, black text, and a "days to go" label under the count. The color picker for reminders is now a visual, tappable row of colored circles. Error alerts display context-appropriate messages with proper recovery suggestions.
- **Dual-Screen (iPhone Duo) Support**: On the iPhone Duo's large inner screen (or any full-screen window at least 600pt wide), `ReminderListView` shows a list/detail split: the reminder list on the left (~40% width, 300–420pt) and the selected reminder's detail on the right, separated by a divider. The top reminder is selected by default and the selected tile is outlined in the accent colour. If iOS reports a hinge dividing the window (iOS 27.1+ `.division` reserved region), the panes are placed either side of the hinge instead. The front (cover) screen, narrow multitasking windows and other iPhones keep the original single-screen push navigation. Layout logic lives in `DualScreenLayout`. A toolbar button on the inner screen hides the list (`collapsesPrimary`, remembered in `detailFillsInnerScreen`) so the selected reminder fills the screen with Now and Then side by side; the detail keeps its state when toggled.
- **Accessibility**: Explicit accessibility labels and hints have been added to key interactive elements across `ReminderListView`, `ReminderDetailView`, `ReminderTile`, `AddReminderView`, and `EditReminderView`, improving the experience for VoiceOver users.
- **Localization**: All user-facing strings are hardcoded in English. The project is not set up for localization.
- **Assets**: The project includes an `AppIcon` and an `AccentColor` in `Assets.xcassets`.

## Privacy & Permissions

- **Photo/Calendar Access**: The app correctly uses `PHPhotoLibrary.requestAuthorization` and `EKEventStore.requestFullAccessToEvents` to request permissions.
- **Location Access**: The app uses `CLLocationManager.requestAlwaysAuthorization` to enable background location tracking. Location tracking uses continuous updates with 20-meter distance filter for detailed movement history. The first location of each day is always recorded. Data is stored locally on the device only (never in iCloud) and automatically cleaned up after 90 days. The expanded map sends coordinates to Apple for place names and Look Around.
- **Permission Prompts**: Location is requested at launch (after onboarding on a first run); notification permission is requested when the user first turns on "Notify me" (with a link to Settings if it was denied); photos and calendar are requested when first used. The list's photo tiles never trigger a prompt. The app gracefully handles permission denial by showing alerts with helpful recovery suggestions.
- **Privacy Manifest**: The `Info.plist` file contains the necessary usage descriptions: `NSPhotoLibraryUsageDescription`, `NSCalendarsUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`, and `NSLocationAlwaysUsageDescription`. Background location updates are declared in `UIBackgroundModes`.

## Build/Tooling

- **Linters/Formatters**: **SwiftLint** has been integrated into the project with a `.swiftlint.yml` configuration file to enforce code style and conventions.
- **Build Settings**: The project has standard Debug and Release configurations. **App Groups** have been configured to enable data sharing between the main app and the widget extension. A new **`DaysToGoKit` framework** has been added to encapsulate shared code, resolving dependency issues between the main app and its extensions.
- **CI/CD**: There is no evidence of a Continuous Integration or Continuous Deployment pipeline.

## Recent Changes

### November 2025 - Historical Events Filtering Enhancement

**Wikipedia "On This Day" Exact Year Matching**
- Modified `WikipediaService` to filter events by exact year match (not just day/month)
- Excluded recurring holidays entirely from historical events display
- Events now show only what happened on that specific date in that specific year
- Provides more relevant, personalized historical context for reflection dates
- See `02_IMPROVEMENTS_PLAN.md` → "Post-Phase 14 Enhancements" for detailed documentation

### November 2025 - Enhanced Location Tracking

**More Detailed Movement History**
- Switched from significant location changes (~500m) to continuous updates (20m distance filter)
- Implemented daily first location recording - always captures where the day started
- Improved accuracy from 100m to Best for more precise tracking
- First location of each day is always recorded regardless of accuracy
- Subsequent locations still filter for good accuracy (< 100m)
- Provides much more detailed movement history throughout each day
- See `02_IMPROVEMENTS_PLAN.md` → "Post-Phase 14 Enhancements" for detailed documentation

### November 2025 - Display Options Settings

**Customizable Reminder Data Visibility**
- Added new Display Options settings submenu (Settings → Data Sources → Display Options)
- Users can toggle visibility of 4 data types: Photos, Calendar Events, On This Day, Location
- When toggled off, sections are completely hidden (no placeholders, no empty states)
- Preferences persist via UserDefaults and default to all enabled
- Provides privacy and customization control over reminder detail views
- See `02_IMPROVEMENTS_PLAN.md` → "Post-Phase 14 Enhancements" for detailed documentation

### November 2025 - UI Improvements for Reminder Tiles and Widgets

**Enhanced Visual Consistency and Readability**
- **Reminder Tiles**: All text now renders in black for consistent readability on pastel backgrounds
- **Reminder Tiles**: Colored borders increased from 3pt to 6pt for better urgency visibility
- **Reminder Tiles**: Border colors indicate urgency (red=overdue, yellow=today, green=within 7 days)
- **Home Screen Widget**: Text changed to black for consistent appearance
- **Home Screen Widget**: No borders for cleaner, simpler widget design
- Improved contrast and readability across both light and dark mode

### November 2025 - Reminders/History Split View

**Organized List View with Timeline Separation**
- Added segmented control to switch between "Reminders" and "History" views
- **Reminders view**: Shows today and future events (daysRemaining >= 0), sorted earliest to latest
- **History view**: Shows past events (daysRemaining < 0), sorted most recent to earliest
- Contextual empty states for each view mode
- Current day events (daysRemaining = 0) appear in Reminders list
- View selection managed by ReminderListViewModel with published selectedView property
- See `02_IMPROVEMENTS_PLAN.md` → "Post-Phase 14 Enhancements" for detailed documentation

### November 2025 - Smart Date Selection for History View

**Context-Aware Data Fetching**
- **Reminders view**: Uses reflection date to show what happened X days ago (unchanged)
- **History view**: Uses actual reminder date to show what happened on that day
- ReminderDetailViewModel.dateForDataFetching computed property intelligently selects appropriate date
- Affects all data types: Photos, Calendar Events, Historical Events, Location
- ReminderDetailView displays different date layouts for past vs future reminders
- Past reminders show "Showing data from this day" caption for clarity
- Makes History view meaningful by showing actual event day data instead of calculated future dates
- See `02_IMPROVEMENTS_PLAN.md` → "Post-Phase 14 Enhancements" for detailed documentation

### November 2025 - UI Refinement: Header Removal

**Cleaner List View Design**
- Removed "Your Reminders" large title header from main list view
- Segmented control now appears directly at the top of the view
- More space for reminder content
- Cleaner, more minimal design aesthetic
- Navigation bar already displays "Days To Go" app title

### December 2025 - About Section Enhancement

**Developer Attribution and Technology Information**
- Added Developer row to About section showing "Jon Wright"
- Added Built with row showing "SwiftUI & CloudKit"
- Consistent visual styling with existing About section items
- Professional attribution with system icons (person.circle, hammer.circle)
- Provides transparency about app creator and core technologies

### December 2025 - Color Picker Enhancement

**Expanded Color Palette and Grid Layout**
- Expanded color palette from 8 to 12 pastel colors
- Added 4 new colors: Pastel Teal, Pastel Lavender, Pastel Peach, Pastel Mint
- Changed layout from horizontal scrolling to 2×6 grid (LazyVGrid)
- All colors now visible without scrolling
- Improved color selection experience with organized grid presentation

### December 2025 - App Icon Configuration Fix

**Asset Catalog Correction**
- Fixed app icon not displaying on device/simulator
- Resolved issue where icon images were in "AppIcon 1.appiconset" instead of "AppIcon.appiconset"
- Renamed asset catalog folder to correct name for Xcode recognition
- All 15 icon sizes now properly configured and displaying on devices

### December 2025 - Swipe-to-Delete Functionality

**List Interaction Enhancement**
- Added swipe-to-delete gesture for reminder tiles
- Swipe left to reveal red delete button with trash icon
- Full swipe gesture for instant deletion
- Works in both Reminders and History views
- Uses native iOS List with swipeActions for familiar UX
- Maintains visual design with custom row insets and hidden separators

### December 2025 - "Today" Display Enhancement

**Improved Date Presentation**
- Reminders with 0 days remaining now display "Today" instead of "0 days left"
- Applied to both reminder tiles and home screen widget
- Widget uses appropriately sized font (40pt) for "Today" text
- Provides clearer, more natural indication of current-day events
- Updated accessibility labels to announce "Today" for VoiceOver users

### December 2025 - Enhanced Date Format with Day of Week

**Improved Date Readability**
- All dates now display with day of week (e.g., "Saturday 13 December 2025")
- Applied to reminder tiles in list view
- Applied to both reminder date and reflection date in detail view
- Detail view changed from horizontal to vertical layout for better readability
- Provides better planning context (weekend vs weekday identification)
- Format: weekday (full), day, month (full), year

### December 2025 - History View Border Removal

**Cleaner History Display**
- Removed colored urgency borders from reminder tiles in History view
- History reminders now display with only their pastel background colors
- Reminders view maintains colored borders (red/yellow/green) for urgency indicators
- Added `showUrgencyBorder` parameter to `ReminderTile` component
- Provides cleaner, less visually busy appearance for past events
- Urgency borders are only relevant for upcoming reminders, not historical ones

### December 2025 - History Detail Empty State Fix

**Correct Date Display in Empty States**
- Fixed empty state placeholders in History detail view to show correct date
- Previously showed reflection date (future) instead of actual reminder date (past)
- Updated all four empty state sections: Photos, Calendar Events, Historical Events, Location
- Now uses `dateForDataFetching` computed property from ViewModel
- Empty states for past reminders now correctly reference the actual event date
- Provides consistency with the data being fetched and displayed

### December 2025 - Reminder Form Reorganization

**Cleaner Form Layout with Defined Sections**
- Reorganized reminder form into four clearly defined sections
- Separated Title, Date, Details, and Colour into individual sections
- Each field now has its own dedicated section with clear header
- Updated placeholders: "Enter reminder title" and "Select date" for better clarity
- Applies to both Add Reminder and Edit Reminder views via shared ReminderFormView
- Improved visual hierarchy and easier scanning of form structure
- More consistent with iOS form design patterns

### December 2025 - Positive "Days Ago" for History

**Natural Language for Past Reminders**
- Changed display for past reminders from negative "days left" to positive "days ago"
- History tiles now show "5 days ago" instead of "-5 days left"
- Detail view for past reminders now includes "X days ago" display
- Added `daysText` computed property to ReminderTile for clean formatting logic
- More natural language: past events described as "ago", future events as "left"
- Applied to both reminder tiles and detail view
- Updated accessibility labels to announce correct phrasing

### December 2025 - Reminder Detail View Reorganization

**Clearer Information Hierarchy for Future Reminders**
- Reorganized detail view for future/today reminders into two distinct sections
- Top section shows reminder information: Title, Date, Days to go, Details
- Second section shows reflective data with "What happened on" heading
- Reflection date displayed prominently below the section heading
- Clear visual separation between reminder info and historical/reflective data
- History view layout unchanged - maintains existing structure
- Improved readability and understanding of what data is being shown

### December 2026 - iPhone Duo Dual-Screen Support

**Spanning Both Screens on Hinged iPhones**
- New reusable `DualScreenLayout` view (`DaysToGo/DualScreenLayout.swift`) that splits content either side of the hinge using iOS 27.1's `ReservedRegion` (`.division`) API
- Reacts to fold/unfold via `onHingeChange`; falls back to a single full-screen layout when folded, on older iOS, or on single-screen devices
- `ReminderListView` shows the list on one screen and `ReminderDetailView` on the other when open; tapping a reminder updates the second screen
- First reminder is auto-selected; newly added reminders are selected immediately; deleted or filtered-out selections fall back to the first reminder
- Single-screen behaviour (NavigationView push to detail) is unchanged
- Verified on a physical iPhone Duo (iPhone19,4, iOS 27.2.1) in both folded and open states

### December 2026 - DeepSeek "News on This Day"

**Real News Stories, Summarised by AI**
- Replaced the Wikipedia "On This Day" section (`WikipediaService`, `HistoricalEvent`) with a news digest for the reminder's reflection day
- `NewsSourceService` fetches stories from GDELT (user's country, 2017+) and Wikipedia Current events (world news, ~20 years)
- `DeepSeekNewsService` summarises only the fetched headlines via the DeepSeek chat API in JSON mode, prioritising the profile country
- Summaries cached on device per day + country; ↻ button on the section forces a refresh; changing profile country loads that country's summary
- New Settings → AI → DeepSeek screen: save/test/remove API key (Keychain, this device only) and clear stored summaries
- Story cards show a national (📍) or world (🌐) marker and links to source articles
- GDELT rate limit (1 request / 5s) handled with a single delayed retry

### December 2026 - Inner Screen List/Detail Split

**Using the iPhone Duo's Inner Screen Real Estate**
- The inner screen is a single large display, so the hinge-region split never triggered there; the split is now based on window width
- Windows at least 600pt wide (inner screen ~670pt; front screen ~466pt) show the list on the left and the selected reminder's detail on the right
- Top reminder selected by default; tapping a reminder updates the detail pane without navigating
- Front screen behaviour unchanged; narrow multitasking windows on the inner screen also keep single-screen navigation
- Hinge-based split retained for windows the system divides with a `.division` reserved region

### December 2026 - News Digest Settings

**Choose the Number of Stories and Your Interests**
- Settings → DeepSeek → News Digest: a stepper for the number of stories (3–15, default 6) and a free-text interests field (up to 500 characters)
- Both are passed to the DeepSeek prompt; matching headlines are prioritised while still covering the day's biggest news, and the model is told never to invent stories
- Stored summaries are keyed by these settings, so changing them produces a fresh digest
- `max_tokens` scales with the story count

### December 2026 - Expanded Map with Timeline and Geotagged Photos

**A Full Map of the Day**
- The map card shows the route with start/end pins, distance and time span; tapping it opens `ExpandedMapView`
- Map styles, compass, scale, 3D pitch, fit-route button; timeline scrubbing and playback with place names and Look Around
- iPhone Duo unfolded: geotagged photos (`GeoPhotoService`) as map pins and a gallery beside the map, linked to the timeline

### December 2026 - Location History: More Points and Per-Day Storage

**Whole Days, Less Writing**
- Fixed `fetchLocations` returning only the first 50 points of a day (cutting off afternoons); it now returns up to 1000, spread evenly across the day
- Location history moved from one `locations.json` (rewritten on every 20 m update) to one file per day with batched writes; the old file is migrated automatically on first launch

### December 2026 - Multi-Day Reminders (Holidays)

**Flip Through Every Day of a Trip**
- Optional `endDate` on `Reminder` ("Multiple days" in the add/edit form)
- Upcoming trips count down to the first day; trips in progress show "Day N of M" in the list and widget; finished trips move to History
- Day flipper in the detail view (arrows, day strip, swipe) loads photos, calendar, news and map for each day
- Annual repeats keep the trip's length
- **Release note:** `endDate` is a new CloudKit field. It is created automatically in the Development environment; deploy the schema to Production before an App Store release

### December 2026 - UI Polish: Delete Safety, Permissions and Photos

**Behaviour Fixes from the UI Review**
- Edit and Delete moved to the detail toolbar; Delete asks for confirmation
- Swipe-delete in the list shows a 5-second Undo toast before deleting
- Fixed deletes of reminders loaded from disk never reaching CloudKit (they came back after a sync)
- Notification permission asked when "Notify me" is first turned on, not at launch; location asked after onboarding
- Reflection photos at full resolution in an adaptive grid with a zoomable viewer
- Consistent section headers; empty sections collapsed into one line; calendar events with a time column; haptics when flipping days
- No chevrons beside list tiles; widget "days to go" label

### December 2026 - Then & Now

**The Reminder Detail as Future and Past**
- `NowCard`: reminder colour, large counting-up countdown, `TimeMirror` timeline for upcoming reminders
- "Then" panel: the reflection date with how it was chosen, the day flipper, and that day's data
- Side by side on wide windows; inner-screen toolbar button hides the list so the reminder fills the screen

### December 2026 - Countdown Tiles

**A List That Reads at a Glance**
- Hero / regular / compact tiles by urgency, with large rounded counts and soft gradients
- Status badges instead of coloured borders
- History tiles backed by a photo from the day (`TilePhotoLoader`)
- Widget uses the matching gradient


### December 2026 - One Timeline

- Reminders and History merged into one scrolling timeline with a "Today" marker; opens on Today, past above, upcoming below
- Month labels, a left-hand rail (dots for single days, coloured bars for trips) and a floating "Today" button

### December 2026 - News Interests Searched Directly

- Interests were only passed to DeepSeek as a priority, so stories missing from the general UK headlines (e.g. an Everton match) could never appear. The app now searches Google News for each interest on that day and gives those stories about a third of the digest
- GDELT retries up to four times (it often refused the first requests, leaving only world news)
- Digests made before this change are regenerated automatically

### December 2026 - Review Fixes: Private iCloud, Sync, Widget, Notifications

- Reminders moved from the CloudKit public database (readable by every user of the app) to the private database. On first launch the device's reminders upload to the private database; each reminder's old public copy is deleted only once it is confirmed in the private database. A copy of the reminders file from before the move is kept in the app's Documents folder (`reminders-before-private-sync.json`)
- Deletes on one device no longer come back from another device; offline deletes are retried
- Edits now reach iCloud (saving a rebuilt record without a change tag was rejected by CloudKit)
- Returning from a reminder keeps your place on the timeline (it only opens on Today the first time)
- The widget refreshes just after midnight
- "Day of event" notifications are scheduled when the reminder is saved before 9am that day; reminders synced from another device get notifications; turning notifications off removes pending ones
