# 02_IMPROVEMENTS_PLAN.md

This document outlines a prioritized plan to refactor, enhance, and professionalize the DaysToGo application.

## Completed (Phase 1)

These items were completed in the first phase of improvements.

1.  **Refactor to MVVM with Dependency Injection**
    - **Status**: ✅ Completed
    - **Summary**: Introduced ViewModels for `ReminderListView` and `ReminderDetailView`, moved business logic out of views, and defined service protocols for dependency injection.

2.  **Robust Error & Permission Handling**
    - **Status**: ✅ Completed
    - **Summary**: Implemented a centralized error handling system using a custom `AppError` type. The app now shows user-friendly alerts for permission denials and other errors.

3.  **Establish Unit Test Coverage**
    - **Status**: ✅ Completed
    - **Summary**: Added unit tests for the `Reminder` model and the ViewModels, using mock services to ensure testability and prevent regressions.

## Completed (Phase 2)

These items were completed in the second phase of improvements.

1.  **UI Polish: Loading & Empty States**
    - **Status**: ✅ Completed
    - **Summary**: Implemented `ProgressView` indicators for asynchronous data loading and enhanced empty state views with more engaging visuals and descriptive text.

2.  **Add Code Quality Tooling**
    - **Status**: ✅ Completed
    - **Summary**: Integrated SwiftLint into the project. Although we faced environment-specific issues running it, the configuration is in place for future use.

3.  **Improve Accessibility**
    - **Status**: ✅ Completed
    - **Summary**: Added explicit accessibility labels and hints to key interactive elements across various views, significantly improving the app's accessibility for VoiceOver users.

## Completed (Phase 3)

These items were completed in the third phase of improvements.

1.  **iCloud Sync**
    - **Status**: ✅ Completed
    - **Summary**: Replaced the local file-based persistence with CloudKit, allowing reminders to sync automatically and seamlessly across a user's devices.

2.  **Home Screen Widgets**
    - **Status**: ✅ Completed
    - **Summary**: Created a new Widget Extension to display upcoming reminders on the user's Home Screen, providing at-a-glance information.

## Completed (Phase 4)

These items were completed in the fourth phase of improvements.

1.  **Enhanced Reminder Customization**
    - **Status**: ✅ Completed
    - **Summary**: Added `description` and `backgroundColor` properties to the `Reminder` model. Users can now add detailed descriptions and select from 8 pastel background colors for their reminders.

2.  **Improved Reminder List Layout**
    - **Status**: ✅ Completed
    - **Summary**: The `ReminderListView` now displays reminders in a full-width list, providing a cleaner and more spacious layout.

3.  **Description Display in Detail View**
    - **Status**: ✅ Completed
    - **Summary**: The `ReminderDetailView` now prominently displays the reminder's description, offering more context to the user.

## Completed (Phase 5)

These items were completed in the fifth phase of improvements.

1.  **Visual Color Picker**
    - **Status**: ✅ Completed
    - **Summary**: Replaced the text-based color picker with a visual one, allowing users to see and tap the colors directly.

2.  **Improved UI/UX**
    - **Status**: ✅ Completed
    - **Summary**: Made several UI/UX improvements, including a more obvious border for the selected color, a cleaner title in the main list, and larger fonts on the reminder tiles.

## Completed (Phase 6)

These items were completed in the sixth phase of improvements.

1.  **Shared Framework Architecture**
    - **Status**: ✅ Completed
    - **Summary**: Introduced a new `DaysToGoKit` framework to encapsulate shared code (like `Reminder` and `PastelColor`). This provides a robust and modular architecture for sharing code between the main app and its extensions.

2.  **Dependency Cycle Resolution**
    - **Status**: ✅ Completed
    - **Summary**: Refactored the widget update mechanism to use `NotificationCenter` for communication between the app and the widget, effectively breaking a problematic dependency cycle.

## Completed (Phase 7) - Critical Foundation Fixes

These items addressed critical foundation issues that could impact data integrity and code maintainability.

1.  **Resolve Inconsistent Model Location**
    - **Status**: ✅ Completed
    - **Priority**: Critical
    - **Summary**: Audited and consolidated model files. Removed duplicate `Reminder.swift` and `PastelColor.swift` from `DaysToGo/Models/` directory. All shared models now live exclusively in `DaysToGoKit` framework. Only app-specific ViewModels (like `CalendarEventViewModel`) remain in the main app.
    - **Files**: `DaysToGoKit/Reminder.swift`, `DaysToGo/Models/`

2.  **Fix CloudKit Data Reconciliation**
    - **Status**: ✅ Completed
    - **Priority**: Critical
    - **Summary**: Implemented proper merge logic in `ReminderStore` using modification timestamps. Added `modifiedAt` property to `Reminder` model. The new `mergeReminders()` method compares local and cloud data, resolves conflicts based on modification dates, uploads local-only reminders, and properly handles all sync scenarios without data loss.
    - **Files**: `ReminderStore.swift`, `DaysToGoKit/Reminder.swift`

3.  **Fix MainActor Consistency**
    - **Status**: ✅ Completed
    - **Priority**: High
    - **Summary**: Marked `ReminderStore` class with `@MainActor` since it's an `ObservableObject` that updates UI-bound properties. Removed explicit `MainActor.run` calls that are now redundant. All property updates now consistently happen on the main thread.
    - **Files**: `ReminderStore.swift`

4.  **Replace Print Statements with Proper Logging**
    - **Status**: ✅ Completed
    - **Priority**: High
    - **Summary**: Created `Logger.swift` with structured logging using `OSLog`. Replaced all 8 `print()` statements with appropriate log calls using categorized loggers (CloudKit, Photos, Calendar, General, Widget) with proper log levels for better debugging and production monitoring.
    - **Files**: `Services/Logger.swift`, `ReminderStore.swift`, `PhotoFetcher.swift`, `DaysToGoApp.swift`

5.  **Extract Hardcoded Strings to Constants**
    - **Status**: ✅ Completed
    - **Priority**: High
    - **Summary**: Created `DaysToGoKit/Constants.swift` to centralize all hardcoded values. Extracted App Group ID, widget kind, reminders filename, and notification names into the `AppConstants` enum and `Notification.Name` extension. Updated all files to use these constants, preventing typos and simplifying future updates.
    - **Files**: `DaysToGoKit/Constants.swift`, `ReminderStore.swift`, `DaysToGoWidget.swift`, `DaysToGoApp.swift`

## Completed (Phase 8) - Architecture & Organization

These items improved code organization, maintainability, and architectural consistency.

1.  **Reorganize Service Protocols**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Created `DaysToGoKit/Protocols.swift` to consolidate all service protocol definitions (`ReminderStoring`, `PhotoFetching`, `CalendarFetching`). Removed protocols from `Reminder.swift` and `AppServices.swift`. Added comprehensive documentation for each protocol and method. Updated all implementing files to import DaysToGoKit.
    - **Files**: `DaysToGoKit/Protocols.swift`, `DaysToGoKit/Reminder.swift`, `AppServices.swift`, `PhotoService.swift`, `CalendarService.swift`, `MockServices.swift`

2.  **Rename PhotoFetcher File**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Renamed `PhotoFetcher.swift` to `PhotoService.swift` for consistency with the class name and `CalendarService.swift`. Used `git mv` to preserve file history.
    - **Files**: `PhotoFetcher.swift` → `Services/PhotoService.swift`

3.  **Implement Service Container Pattern**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Created `ServiceContainer` class with dependency injection pattern. Provides shared singleton instance for production use and supports custom instances for testing. Updated `ReminderDetailViewModel` with convenience initializer that uses the service container. Updated `SettingsView` to accept calendarService via initializer with default from service container. Added comprehensive documentation.
    - **Files**: `Services/ServiceContainer.swift`, `ViewModels/ReminderDetailViewModel.swift`, `SettingsView.swift`

4.  **Enhance AppError Types**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Expanded `AppError` enum from 2 to 5 cases: added `networkUnavailable`, `cloudKitError(CKError)`, and `dataCorruption`. Implemented computed properties `shouldRetry` and `shouldShowSettingsButton` for intelligent error handling. Enhanced `recoverySuggestion` with specific guidance for each error type, including CloudKit-specific errors (network unavailable, not authenticated).
    - **Files**: `AppServices.swift`

5.  **Consolidate NotificationCenter Usage**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Removed all 5 manual `.remindersDidChange` notification posts from ReminderStore CRUD operations. Created private `notifyChanges()` method called from `didSet` block on `reminders` array. All reminder changes now automatically trigger notifications in a single location, simplifying maintenance and ensuring consistency.
    - **Files**: `ReminderStore.swift`

6.  **Extract Shared Form Component**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Created reusable `ReminderFormView` component containing the shared form layout (title field, date picker, description editor, color picker). Updated both `AddReminderView` and `EditReminderView` to use the shared component, eliminating code duplication and ensuring consistent form behavior.
    - **Files**: `ReminderFormView.swift`, `AddReminderView.swift`, `EditReminderView.swift`

7.  **Swift 6 Concurrency Compliance**
    - **Status**: ✅ Completed
    - **Priority**: High
    - **Summary**: Resolved all Swift 6 concurrency warnings to ensure the codebase is future-proof. Marked `ReminderStoring` protocol with `@MainActor` to ensure all conforming types are properly isolated. Updated service initializers to use optional parameters with nil defaults (accessing MainActor properties in initializer body) to avoid actor-crossing violations. Made `ReminderStore.init()` nonisolated with MainActor work properly isolated in Task blocks. Updated all mock services to be MainActor-isolated.
    - **Files**: `DaysToGoKit/Protocols.swift`, `Services/ServiceContainer.swift`, `ReminderStore.swift`, `ViewModels/ReminderDetailViewModel.swift`, `SettingsView.swift`, `MockServices.swift`

## Completed (Phase 9) - Performance, Polish & Testing

These items optimized performance, improved code quality, and enhanced the codebase.

1.  **Add Offline Support Indication**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Implemented `SyncState` enum (synced, syncing, offline, error) as published property in ReminderStore. Added state tracking to fetchReminders() with network error detection. CloudKit errors now properly set offline or error states with appropriate logging.
    - **Files**: `ReminderStore.swift`

2.  **Improve Widget Data Freshness**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Added file existence validation, modification date checking (warns if data is older than 1 hour), and JSON structure validation. Widget now handles corrupted or stale data gracefully with better error resilience.
    - **Files**: `DaysToGoWidget.swift`

3.  **Implement Photo/Calendar Data Caching**
    - **Status**: ✅ Completed
    - **Priority**: Medium
    - **Summary**: Added cache keys (`cachedReflectionDate`, `cachedCalendarIDs`) to ReminderDetailViewModel. Photos and calendar events are now only fetched when the reflection date or enabled calendars change, preventing redundant API calls and reducing battery drain.
    - **Files**: `ViewModels/ReminderDetailViewModel.swift`

4.  **Fix Photo Shuffling Inconsistency**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Removed photo shuffling. Photos are now consistently ordered by creation date (newest first), providing predictable results each time a reminder is viewed.
    - **Files**: `Services/PhotoService.swift`

5.  **Remove Redundant NavigationViews**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Removed redundant `NavigationView` wrappers from AddReminderView, EditReminderView, and SettingsView. These sheet views now use navigation modifiers directly, resulting in cleaner code and proper navigation hierarchy.
    - **Files**: `AddReminderView.swift`, `EditReminderView.swift`, `SettingsView.swift`

6.  **Create Reusable Binding Extension**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Created `BindingExtensions.swift` with `.isPresent` extension for optional bindings. Removed duplicated `hasError` binding implementations from ReminderDetailViewModel and SettingsView. Both now use `$alertError.isPresent` for cleaner, reusable code.
    - **Files**: `Extensions/BindingExtensions.swift`, `ViewModels/ReminderDetailViewModel.swift`, `SettingsView.swift`, `ReminderDetailView.swift`

7.  **Extract Magic Numbers to Constants**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Created `AnimationTiming` enum in Constants.swift with `splashDuration` (2.0s) and `listAnimationDelay` (0.1s). Updated DaysToGoApp and ReminderListView to use these named constants for better maintainability.
    - **Files**: `DaysToGoKit/Constants.swift`, `DaysToGoApp.swift`, `ReminderListView.swift`

8.  **Clean Up Incomplete RecordType Enum**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Updated `recordType` static property to use `RecordType.reminder.rawValue` instead of hardcoded string, making the enum actually useful and avoiding duplication.
    - **Files**: `DaysToGoKit/Reminder.swift`

9.  **Remove Force Unwrapping**
    - **Status**: ✅ Completed
    - **Priority**: Low
    - **Summary**: Replaced force unwrap in CalendarService date calculation with guard statement that returns empty array if date calculation fails, providing graceful error handling.
    - **Files**: `Services/CalendarService.swift`

## Code Review Summary

A comprehensive code review identified 24 improvement opportunities across three priority levels. The application has a solid MVVM foundation with good separation of concerns from previous refactoring phases.

### Phase Status

- **Phase 7**: ✅ **Completed** - Fixed critical data integrity and consistency issues
  - Resolved model file duplication
  - Implemented proper CloudKit merge logic with conflict resolution
  - Added MainActor consistency
  - Replaced all print statements with OSLog
  - Centralized all constants

- **Phase 8**: ✅ **Completed** - Enhanced architecture and reduced code duplication
  - Reorganized service protocols into dedicated Protocols.swift
  - Renamed PhotoFetcher to PhotoService for consistency
  - Implemented Service Container pattern for dependency injection
  - Enhanced AppError with 3 new cases and smart error handling
  - Consolidated all NotificationCenter usage to single location
  - Extracted shared ReminderFormView component
  - Achieved Swift 6 concurrency compliance (no warnings)

- **Phase 9**: ✅ **Completed** - Optimized performance, enhanced code quality, and improved user experience
  - Implemented offline support indication with SyncState enum
  - Added widget data freshness validation and stale data warnings
  - Implemented intelligent caching for photos and calendar events
  - Fixed photo ordering to be consistent (creation date sorted)
  - Removed redundant NavigationView wrappers
  - Created reusable `.isPresent` binding extension
  - Extracted magic numbers to AnimationTiming constants
  - Cleaned up RecordType enum implementation
  - Removed all force unwrapping for safer code

## Post-Phase 9 Bug Fixes

After completing Phase 9, several UI issues were discovered and resolved:

1. **Fixed Missing Save/Cancel Buttons in Sheets**
   - **Status**: ✅ Completed
   - **Issue**: After removing "redundant" NavigationViews in Phase 9, sheet-presented views (AddReminderView, EditReminderView, SettingsView) lost their toolbar buttons
   - **Solution**: Added NavigationStack to sheet views to provide proper navigation context for toolbar modifiers
   - **Files**: `AddReminderView.swift`, `EditReminderView.swift`, `SettingsView.swift`

2. **Fixed Persistent Error Alert Loop**
   - **Status**: ✅ Completed
   - **Issue**: When viewing a reminder, permission dialogs for Photos and Calendar would trigger simultaneous error alerts. Dismissing one would immediately show another in an infinite loop
   - **Root Cause**: Race condition between parallel photo and calendar tasks both trying to set `alertError`
   - **Solution**:
     - Added checks to only set `alertError` if one isn't already present
     - Updated alert presentation to explicitly clear errors on button taps
     - Added conditional "Open Settings" button based on error type
     - Enhanced alerts with proper error messages using `recoverySuggestion`
   - **Files**: `ViewModels/ReminderDetailViewModel.swift:106-135`, `ReminderDetailView.swift:173-189`, `SettingsView.swift:43-59`

3. **Fixed Binding Extension Compiler Warning**
   - **Status**: ✅ Completed
   - **Issue**: "Comparing non-optional value of type 'Value' to 'nil' always returns true" warning
   - **Solution**: Refactored `.isPresent` extension to use Mirror reflection for proper Optional type detection
   - **Files**: `Extensions/BindingExtensions.swift`

All three phases (7, 8, and 9) plus post-release bug fixes are now complete. The codebase has a robust foundation with proper data synchronization, consistent threading, structured logging, centralized constants, well-organized protocols, dependency injection, intelligent error handling, minimal code duplication, full Swift 6 concurrency compliance, performance optimizations, enhanced user experience, and reliable error alert management. The architecture is production-ready and future-proof.

## Completed (Phase 10) - News Headlines Feature [REPLACED IN PHASE 11]

This phase added news headlines functionality to show relevant news from reflection dates. **Note: This implementation was replaced in Phase 11 with a free Wikipedia-based solution due to cost concerns ($449/month for NewsAPI.org).**

1. **News Headlines Integration with Apple Intelligence**
   - **Status**: ✅ Completed (Later replaced with Wikipedia in Phase 11)
   - **Summary**: Integrated NewsAPI.org to fetch historical news headlines from reflection dates. Added Apple Intelligence enhancement for iOS 18+ devices to provide AI-generated summaries. Implemented complete service architecture following existing patterns (NewsHeadline model, NewsFetching protocol, NewsService implementation).
   - **Implementation Details**:
     - Created `NewsHeadline` model in DaysToGoKit with support for title, description, source, publishedAt, url, imageUrl, and optional aiSummary
     - Added `NewsFetching` protocol with `fetchHeadlines(from:maxCount:)` and `enhanceWithAI(_:)` methods
     - Implemented `NewsService` with NewsAPI.org REST API integration, including search query requirement ("news OR world OR breaking")
     - Enhanced headlines with Apple Intelligence summaries on iOS 18+ using NaturalLanguage framework
     - Added intelligent caching to prevent redundant API calls (only fetches when reflection date changes)
     - Integrated into ReminderDetailViewModel with parallel loading alongside photos and calendar events
     - Updated ReminderDetailView UI with dedicated news section showing headlines, sources, AI summaries, and "Read more" links
     - Implemented secure API key configuration via Config.plist (excluded from git) or UserDefaults
     - Added comprehensive error handling with detailed logging for debugging
     - Created MockNewsService for unit testing
   - **API Limitations**:
     - Free tier limited to 100 requests/day
     - Historical data only available for last 30 days
     - Requires search query parameter (NewsAPI /everything endpoint requirement)
   - **User Experience**:
     - Reminders with reflection dates within last 30 days show news headlines from that date
     - iOS 18+ users see AI-enhanced summaries automatically
     - Older devices show headlines without summaries
     - Graceful degradation when API key not configured or date out of range
   - **Files**: (All removed in Phase 11)
     - New: `DaysToGoKit/NewsHeadline.swift`, `DaysToGo/Services/NewsService.swift`, `DaysToGo/Config.plist.template`, `NEWS_API_SETUP.md`, `.gitignore`
     - Modified: `DaysToGoKit/Protocols.swift`, `DaysToGo/Services/ServiceContainer.swift`, `DaysToGo/ViewModels/ReminderDetailViewModel.swift`, `DaysToGo/ReminderDetailView.swift`, `DaysToGoTests/Mocks/MockServices.swift`

## Completed (Phase 11) - Wikipedia "On This Day" Migration

This phase replaced the expensive NewsAPI.org integration with Wikipedia's free "On This Day" feature, providing a cost-effective and more historically rich alternative.

1. **Wikipedia Historical Events Integration**
   - **Status**: ✅ Completed (Updated in Post-Phase 14 with exact year filtering)
   - **Summary**: Replaced NewsAPI.org ($449/month for historical data) with Wikipedia's completely free "On This Day" API. The implementation provides unlimited access to historical events, filtering to show only events matching the exact year of the reflection date while excluding recurring holidays. This provides highly relevant, personalized historical context.
   - **Cost Savings**: $449/month → $0/month (100% free, no API key required)
   - **Data Range**: 30 days (NewsAPI limitation) → All of history (Wikipedia advantage)
   - **Rate Limits**: 100 requests/day → Unlimited reasonable usage
   - **Implementation Details**:
     - Created `HistoricalEvent` model in DaysToGoKit with year, text, eventType (event/birth/death/selected), url, imageUrl, and optional aiSummary
     - Renamed protocol from `NewsFetching` to `HistoricalEventFetching` with methods `fetchEvents(from:maxCount:)` and `enhanceWithAI(_:)`
     - Implemented `WikipediaService` using Wikipedia's REST API: `https://api.wikimedia.org/feed/v1/wikipedia/en/onthisday/all/{MM}/{DD}`
     - Service filters to show only events matching the exact year of the reflection date (e.g., November 16, 2020 shows only events from that date in 2020)
     - Recurring holidays are completely excluded to focus on unique historical events
     - Processes selected events, regular events, births, and deaths (holidays excluded)
     - Retained Apple Intelligence AI enhancement for iOS 18+ devices
     - Updated ServiceContainer to inject `WikipediaService` as `historyService`
     - Updated ReminderDetailViewModel to use `historicalEvents` and `isLoadingHistory` properties
     - Enhanced ReminderDetailView UI with new "📅 On This Day in History" section showing year prominently, event type icons, and Wikipedia links
     - Updated MockHistoryService for unit testing
     - Removed all NewsAPI-related files and configuration
   - **User Experience Improvements**:
     - Highly relevant content showing what actually happened on that exact date in that specific year
     - Works with any date in history, not just recent past
     - Event categorization with visual icons (📅 events, 🎁 births, 🍂 deaths, ⭐ featured)
     - Direct links to detailed Wikipedia articles
     - No repetitive holiday information
     - No configuration required - works immediately
     - Graceful silent failure if Wikipedia unavailable (non-critical feature)
   - **Technical Benefits**:
     - Zero ongoing costs
     - No API key management
     - No rate limit concerns
     - No privacy/tracking concerns
     - More reliable (Wikipedia's infrastructure)
     - Better aligned with app's nostalgic/reflection theme
   - **Files**:
     - **New**: `DaysToGoKit/HistoricalEvent.swift`, `DaysToGo/Services/WikipediaService.swift`
     - **Modified**: `DaysToGoKit/Protocols.swift`, `DaysToGo/Services/ServiceContainer.swift`, `DaysToGo/ViewModels/ReminderDetailViewModel.swift`, `DaysToGo/ReminderDetailView.swift`, `DaysToGoTests/Mocks/MockServices.swift`
     - **Removed**: `DaysToGoKit/NewsHeadline.swift`, `DaysToGo/Services/NewsService.swift`, `DaysToGo/Config.plist`, `DaysToGo/Config.plist.template`, `NEWS_API_SETUP.md`

## Completed (Phase 12) - Onboarding & User Profile Management

This phase added a first-launch onboarding experience and comprehensive user profile management system.

1. **Onboarding & Profile System**
   - **Status**: ✅ Completed
   - **Summary**: Implemented a complete onboarding flow for first-time users to collect name and location data, with a hierarchical settings menu for profile management. The system provides personalization capabilities and sets the foundation for future user-specific features.
   - **Implementation Details**:
     - Created `UserProfile` model in DaysToGoKit with name, location, and helper properties (isIncomplete, greeting)
     - Implemented `UserProfileStore` using UserDefaults for persistence with singleton pattern
     - Built beautiful 3-page onboarding flow with TabView: Welcome → Name (required) → Location (optional)
     - Added onboarding completion tracking and first-launch detection
     - Created `ProfileSettingsView` for editing profile data anytime
     - Restructured `SettingsView` with hierarchical sections: Personal (Profile) and Data Sources (Calendars)
     - Integrated onboarding check in `DaysToGoApp` after splash screen
     - Full-screen modal presentation with smooth animations and page indicators
   - **User Experience**:
     - First launch shows onboarding automatically after splash screen
     - Name is required, location is optional
     - Page-by-page navigation with validation
     - Profile accessible anytime via Settings → Profile
     - User's name displayed in Settings menu for quick reference
     - Clean, modern UI with SF Symbols icons
   - **Data Management**:
     - Profile stored in UserDefaults as JSON
     - Automatic persistence on changes
     - Observable pattern for reactive UI updates
     - Reset capability for testing/debugging
   - **Settings Restructure**:
     - Added "Personal" section with Profile option
     - Moved Calendars to "Data Sources" section
     - Retained "About" section with version info
     - Hierarchical navigation for better organization
   - **Files**:
     - **New**: `DaysToGoKit/UserProfile.swift`, `DaysToGo/UserProfileStore.swift`, `DaysToGo/OnboardingView.swift`, `DaysToGo/ProfileSettingsView.swift`
     - **Modified**: `DaysToGo/DaysToGoApp.swift`, `DaysToGo/SettingsView.swift`

## Completed (Phase 13) - Enhanced Onboarding with Structured Data Collection

This phase improved the onboarding experience with professional data collection patterns, replacing free-text fields with structured inputs for better data quality and user experience.

1. **Structured Name & Country Collection**
   - **Status**: ✅ Completed
   - **Summary**: Enhanced onboarding to collect firstName and surname separately (instead of single "name" field) and replaced free-text location input with a country picker containing 40+ countries. This provides better data quality, eliminates typos, and follows professional form design patterns.
   - **UserProfile Model Changes**:
     - Replaced `name: String` with `firstName: String` and `surname: String`
     - Replaced `location: String` with `country: String`
     - Added `fullName` computed property returning "FirstName Surname"
     - Updated `greeting` to use firstName only ("Hello, FirstName")
     - Updated `isIncomplete` to check firstName (required field)
   - **Onboarding Page 2 (Name Collection)**:
     - Two separate text fields: "First Name" (required) and "Surname" (optional)
     - Proper text content types for autocomplete (`.givenName`, `.familyName`)
     - Validation requires firstName before proceeding
     - Vertical stacking with clean spacing
   - **Onboarding Page 3 (Country Selection)**:
     - Replaced text field with wheel-style Picker
     - 40+ countries including major nations from all continents
     - Alphabetically sorted for easy selection
     - "Other" option for unlisted countries
     - Changed icon from map pin to globe
     - Updated messaging: "Select your country"
   - **Country List Coverage**:
     - North America: USA, Canada, Mexico
     - Europe: 15+ countries (UK, Germany, France, etc.)
     - Asia: Japan, China, India, Singapore, etc.
     - Oceania: Australia, New Zealand
     - South America: Brazil, Argentina, Chile
     - Africa: South Africa, Egypt, Nigeria, Kenya
     - Middle East: UAE, Saudi Arabia, Israel, Turkey
   - **ProfileSettingsView Updates**:
     - Two separate name fields matching onboarding
     - Country picker with same country list
     - Each field tracks changes independently
     - "Save Changes" button appears on edits
     - Updated help text to reference "country" not "location"
   - **UserProfileStore Updates**:
     - `updateProfile()` signature changed to accept firstName, surname, country
     - Maintains UserDefaults persistence
     - Observable pattern for reactive UI updates
   - **SettingsView Display**:
     - Shows `fullName` (computed property) instead of raw name
     - Displays "FirstName Surname" in subtitle
     - Handles empty names gracefully
   - **Benefits**:
     - Better data quality (no spelling mistakes in countries)
     - Professional UX (industry standard to split names)
     - Structured data enables future features (localization, analytics)
     - Faster input (picker vs typing country name)
     - International-friendly approach
   - **Data Format**:
     - Old: `{"name": "John Doe", "location": "San Francisco"}`
     - New: `{"firstName": "John", "surname": "Doe", "country": "United States"}`
   - **Files**:
     - **Modified**: `DaysToGoKit/UserProfile.swift`, `DaysToGo/UserProfileStore.swift`, `DaysToGo/OnboardingView.swift`, `DaysToGo/ProfileSettingsView.swift`, `DaysToGo/SettingsView.swift`

## Completed (Phase 14) - Location Tracking & Movement History

This phase implemented battery-efficient background location tracking to build a history of user movements over time, displaying location data on interactive maps for reflection dates.

1. **Significant Location Tracking System**
   - **Status**: ✅ Completed (Enhanced in Post-Phase 14 with more frequent tracking)
   - **Summary**: Implemented background location tracking using CoreLocation to build a comprehensive movement history over time. Location data for reflection dates is displayed on interactive maps in the reminder detail view, providing users with a visual representation of where they were on corresponding past dates. Originally used significant location changes (~500m), later enhanced to continuous tracking (20m) with daily first location recording.
   - **LocationPoint Model** (`DaysToGoKit/LocationPoint.swift`):
     - Stores latitude, longitude, timestamp, and horizontalAccuracy
     - Converts from CLLocation objects
     - `hasGoodAccuracy` property filters locations with accuracy > 100m
     - `coordinate` property returns CLLocationCoordinate2D for MapKit integration
   - **LocationFetching Protocol** (`DaysToGoKit/Protocols.swift`):
     - `requestAuthorization()` - Async/await permission flow for Always authorization
     - `startTracking()` - Begin significant location monitoring
     - `stopTracking()` - Stop monitoring
     - `fetchLocations(from:maxCount:)` - Retrieve locations for specific date
   - **LocationService Implementation** (`Services/LocationService.swift`):
     - Uses CLLocationManager with significant location changes (NOT continuous tracking)
     - Battery-efficient: Only updates when user moves ~500m (Apple's threshold)
     - Background location updates enabled via Info.plist
     - Distance filter: 100m minimum between points
     - Accuracy filter: Rejects locations with poor accuracy (> 100m)
     - Automatic data management: Keeps last 90 days, older data auto-deleted
     - Local persistence: Stores in JSON file in App Group container
     - Async/await authorization handling with proper state management
     - CLLocationManagerDelegate implementation for location updates
   - **LocationMapView Component** (`LocationMapView.swift`):
     - Interactive SwiftUI Map displaying all location points
     - Markers at each location point with accent color
     - Auto-calculates region to fit all points
     - Chronological path connecting locations
     - Proper coordinate-to-screen conversion for path overlay
   - **ReminderDetailViewModel Updates**:
     - Added `@Published var locationPoints: [LocationPoint]`
     - Added `isLoadingLocations` state tracking
     - Integrated location fetching with existing photo/calendar/history loading
     - Cache-aware: Only reloads when reflection date changes
     - Silent failure handling (not critical if no location data available)
   - **ReminderDetailView Updates**:
     - New "📍 Your Movements" section after historical events
     - Map view showing location history (height: 250)
     - Location count display
     - Loading indicator during fetch
     - Helpful empty state: "No Location Data / Location tracking builds history over time"
     - Clean section separator with Divider
   - **Permission Flow**:
     - Requests Always authorization on app launch in `DaysToGoApp`
     - Starts tracking automatically upon authorization
     - Comprehensive Info.plist usage descriptions for all authorization types
     - UIBackgroundModes includes location for background tracking
     - Graceful error handling with logging
   - **Privacy & Battery Considerations**:
     - Significant location changes only (NOT continuous tracking)
     - Minimal battery impact compared to continuous tracking
     - User must explicitly grant Always authorization
     - Data stored locally, not sent to external servers
     - Automatic 90-day data cleanup to manage storage
     - High accuracy filtering ensures quality data
   - **Data Flow**:
     - Background: LocationService monitors significant changes → stores LocationPoints
     - Foreground: User opens reminder detail → fetch locations for reflection date → display on map
     - No data initially (builds over time as user moves with app installed)
   - **Testing Support**:
     - MockLocationService for unit tests
     - Tracks authorization and tracking state
     - Returns configurable location arrays
   - **Files**:
     - **New**: `DaysToGoKit/LocationPoint.swift`, `Services/LocationService.swift`, `LocationMapView.swift`
     - **Modified**: `DaysToGoKit/Protocols.swift`, `Services/ServiceContainer.swift`, `ViewModels/ReminderDetailViewModel.swift`, `ReminderDetailView.swift`, `DaysToGoApp.swift`, `Info.plist`, `MockServices.swift`

All 14 phases are now complete. The app features a production-ready architecture with comprehensive functionality including location tracking with movement history maps, enhanced onboarding with structured data collection, user profiles, iCloud sync, pull-to-refresh, home screen widgets, historical events from Wikipedia, photo and calendar integration, and Apple Intelligence enhancements. The codebase is cost-effective, maintainable, well-tested, and future-proof with excellent user experience, professional data collection patterns, and privacy-conscious location tracking.

## Post-Phase 14 Enhancements

### Historical Events Filtering (November 2025)

These enhancements refine the Wikipedia "On This Day" feature to provide more relevant and personalized historical context.

1. **Exact Year Matching & Holiday Exclusion**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: The original implementation showed all events that happened on a given day/month throughout history, which often resulted in generic historical trivia that wasn't personally relevant. By filtering to the exact year of the reflection date and removing recurring holidays, users now see events that actually happened on that specific date in their past.
   - **Summary**: Modified Wikipedia historical events to show only events matching the exact year of the reflection date, excluding recurring holidays. This provides more personalized and relevant historical context by focusing on unique events from the specific year rather than general historical trivia.
   - **Implementation Details**:
     - **Year Extraction**: Extract year component from reflection date alongside month/day
     - **Exact Year Filter**: Apply `.filter { $0.year == reflectionYear }` to all parsed events
     - **Holiday Exclusion**: Removed entire holidays section from API response processing
     - **Simplified Parsing**: Cleaned up `parseEvents()` method to remove special holiday handling logic
     - **Enhanced Logging**: Updated log messages to include year for better debugging and monitoring
   - **Code Changes**:
     - `WikipediaService.fetchEvents()`: Added year extraction and filtering logic (lines 16-97)
     - `WikipediaService.parseEvents()`: Removed holiday-specific branching (lines 126-135)
     - Removed processing of `apiResponse.holidays` section entirely
   - **Event Types Included**:
     - ✅ Selected/Featured events
     - ✅ Regular historical events
     - ✅ Notable births
     - ✅ Notable deaths
     - ❌ Recurring holidays (excluded)
   - **User Experience Impact**:
     - **Before**: "November 16" shows Apollo 11 launch (1969), fall of Berlin Wall (1989), random holidays
     - **After**: "November 16, 2020" shows only events from November 16, 2020
     - More personally relevant - shows what actually happened on that exact date in the user's past
     - Cleaner, more focused list without repetitive holiday information
     - Stronger emotional connection to historical context
     - May show fewer events (or none) for recent dates, which is expected and acceptable
   - **Example Scenarios**:
     - Reflection date: March 11, 2011 → Shows Japan earthquake/tsunami events from that exact day
     - Reflection date: September 11, 2001 → Shows 9/11 events from that specific year
     - Reflection date: July 20, 1969 → Shows Apollo 11 moon landing events from that date
     - Reflection date: December 25, 2023 → Shows actual events from 2023, not generic Christmas info
   - **Technical Considerations**:
     - Wikipedia API still returns all years; filtering happens client-side
     - No additional API calls required
     - Maintains performance while improving relevance
     - Graceful degradation: shows empty state if no events match the exact year
   - **Files Modified**:
     - `DaysToGo/Services/WikipediaService.swift` (filtering logic and parsing)
     - `01_CURRENT_STATE.md` (features documentation)
     - `02_IMPROVEMENTS_PLAN.md` (Phase 11 update + this documentation)

2. **Enhanced Location Tracking for Detailed Movement History**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: The original implementation used significant location changes (~500m threshold) which provided sparse data points. Users wanted more detailed tracking to see their actual movement patterns throughout the day, plus guaranteed daily starting points for better context.
   - **Summary**: Enhanced location tracking to capture more frequent movements (20m instead of 500m) and always record the first location of each day. This provides much richer movement history data while maintaining the 90-day storage policy.
   - **Implementation Details**:
     - **Distance Filter**: Reduced from 100m to 20m for more granular tracking
     - **Tracking Mode**: Switched from `startMonitoringSignificantLocationChanges()` to `startUpdatingLocation()` for continuous updates
     - **Accuracy**: Improved from `kCLLocationAccuracyHundredMeters` to `kCLLocationAccuracyBest`
     - **Auto-Pause**: Disabled `pausesLocationUpdatesAutomatically` to continue tracking when stationary
     - **Daily First Location**: Added logic to always record first location of each day regardless of accuracy
     - **Date Tracking**: Added `lastRecordedDate` property to track the last day a location was recorded
   - **Code Changes**:
     - `LocationService.init()`: Updated configuration parameters (lines 29-34)
     - `LocationService.init()`: Initialize `lastRecordedDate` from existing data (lines 39-42)
     - `LocationService.startTracking()`: Changed to use `startUpdatingLocation()` (lines 65-68)
     - `LocationService.stopTracking()`: Changed to use `stopUpdatingLocation()` (lines 70-73)
     - `LocationService.addLocation()`: Added daily first location logic (lines 115-144)
   - **Daily First Location Logic**:
     - Compares current location date to `lastRecordedDate`
     - If it's a new day (or first ever location), always records it
     - Marks location with "FIRST location of day" in logs
     - Updates `lastRecordedDate` to current day
     - Subsequent locations on same day still require good accuracy
   - **Accuracy Filtering**:
     - **First location of day**: Always recorded (even if poor accuracy)
     - **Subsequent locations**: Must have `horizontalAccuracy < 100m`
     - Ensures daily context while maintaining quality data
   - **User Experience Impact**:
     - **Before**: Sparse location data, ~500m between points, might miss days entirely
     - **After**: Detailed movement history, 20m granularity, guaranteed daily starting point
     - Better visualization of daily routines and travel patterns
     - More meaningful context when viewing reflection dates
     - Able to see detailed paths, not just major movements
   - **Example Scenarios**:
     - Morning commute: Can see route taken, stops made along the way
     - Weekend trip: Detailed trail of all locations visited
     - Work day: Can see movement between meetings, lunch locations, etc.
     - Daily start: Always know where each day began, even if stayed in one place
   - **Battery Considerations**:
     - **Important**: This is more battery-intensive than significant location changes
     - Continuous location updates use more power than previous implementation
     - Users should be aware of increased battery usage
     - 90-day data limit helps manage storage and performance
     - Trade-off: More detailed data vs. higher battery consumption
   - **Privacy Considerations**:
     - More frequent tracking = more detailed location history
     - All data still stored locally (not sent to external servers)
     - Automatic 90-day cleanup maintains privacy
     - User has full control via Always authorization setting
   - **Technical Considerations**:
     - Uses same data model (`LocationPoint`)
     - Same 90-day retention policy
     - Same shared App Group storage
     - Compatible with existing map visualization
     - No API changes required
   - **Files Modified**:
     - `DaysToGo/Services/LocationService.swift` (tracking mode, accuracy, daily logic)
     - `01_CURRENT_STATE.md` (features and privacy documentation)

3. **Display Options Settings for Reminder Data Visibility**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: Users wanted control over which data types appear in reminder details. Some users may not want to see certain sections (e.g., privacy concerns with location, no interest in historical events, etc.). Rather than showing empty states, completely hiding sections provides a cleaner, more customized experience.
   - **Summary**: Added a new settings submenu that allows users to toggle visibility of the four data types shown in reminder details: Photos, Calendar Events, On This Day (historical events), and Location. When toggled off, sections are completely hidden with no placeholders or empty states.
   - **Implementation Details**:
     - **Preference Model**: Created `ReminderDisplayPreferences` class with 4 boolean properties
     - **Storage**: Uses UserDefaults for persistence across app launches
     - **Defaults**: All toggles default to `true` (show everything)
     - **Settings UI**: Created `ReminderDisplaySettingsView` with simple toggle list
     - **Detail View**: Updated `ReminderDetailView` to conditionally render sections
     - **Environment Injection**: Preferences injected via SwiftUI environment
   - **Code Changes**:
     - **New Files**:
       - `ReminderDisplayPreferences.swift` - Preference management class
       - `ReminderDisplaySettingsView.swift` - Settings UI for toggles
     - **Modified Files**:
       - `SettingsView.swift` - Added Display Options menu item with eye icon
       - `ReminderDetailView.swift` - Wrapped all 4 sections in conditional checks
       - `DaysToGoApp.swift` - Created and injected displayPrefs into environment
       - `ReminderListView.swift` - Added environment object and passed to SettingsView
   - **Settings Navigation**:
     - Path: Settings → Data Sources → Display Options
     - Icon: Eye symbol (system image: "eye")
     - Position: First item in Data Sources section, above Calendars
   - **Toggle Options**:
     - **Photos**: Controls Photos section visibility
     - **Calendar Events**: Controls Calendar Events section visibility
     - **On This Day**: Controls Historical Events section visibility
     - **Location**: Controls Location Map section visibility
   - **Conditional Rendering Logic**:
     - Each section wrapped in `if displayPrefs.show* { ... }`
     - When `false`: Section completely omitted from view hierarchy
     - No dividers, no loading states, no empty states shown
     - Clean, minimal UI when sections are hidden
   - **User Experience**:
     - **All ON (default)**: Shows all 4 data sections as before
     - **Some OFF**: Only shows enabled sections, seamless layout
     - **All OFF**: Shows only title, date, description, and action buttons
     - Changes take effect immediately when toggles are changed
     - Preferences persist across app launches and restarts
   - **Example Use Cases**:
     - Privacy-focused user disables Location tracking visibility
     - Minimalist user only wants to see Photos, hides everything else
     - User not interested in history disables On This Day
     - User with no calendars connected disables Calendar Events
   - **UI Details**:
     - Toggle style: Switch with accent color tint
     - Section header: "Visible Data Types"
     - Section footer: Explains disabled types won't appear at all
     - Navigation title: "Display Options"
     - Title display mode: Inline
   - **Technical Benefits**:
     - Clean separation of concerns (preferences vs. presentation)
     - Uses SwiftUI environment for clean data flow
     - No prop drilling required
     - Easily extensible for future data types
     - Follows existing CalendarPreferences pattern
   - **Privacy Benefits**:
     - Users can hide location data even if tracking is enabled
     - Provides control over what personal data is displayed
     - No data deleted, just hidden from view
     - Can re-enable anytime to see historical data
   - **Files Modified**:
     - **New**: `DaysToGo/ReminderDisplayPreferences.swift`, `DaysToGo/ReminderDisplaySettingsView.swift`
     - **Modified**: `DaysToGo/SettingsView.swift`, `DaysToGo/ReminderDetailView.swift`, `DaysToGo/DaysToGoApp.swift`, `DaysToGo/ReminderListView.swift`
     - **Documentation**: `01_CURRENT_STATE.md` (features, data model, recent changes)

4. **UI Improvements for Reminder Tiles and Widgets**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: The original text colors used `.primary` which adapted to light/dark mode but sometimes lacked contrast against pastel backgrounds. Borders were thin (3pt) and didn't stand out enough to quickly identify urgent reminders. Users wanted consistent black text for better readability and thicker borders for clearer urgency indicators.
   - **Summary**: Updated ReminderTile and widget UI to use black text for all elements, increased border thickness from 3pt to 6pt on reminder tiles, and removed borders from widgets for a cleaner appearance. These changes improve readability, visual consistency, and urgency recognition.
   - **Reminder Tile Changes** (`ReminderTile.swift`):
     - **Text Color**: Changed all text from `.primary`/conditional colors to `.foregroundColor(.black)`
       - Title text: Now black (line 33)
       - Date text: Now black (line 39)
       - Days remaining text: Now black (line 44) - previously red for overdue
     - **Border Thickness**: Increased from 3pt to 6pt (line 51)
     - **Border Logic**: Unchanged - still shows red/yellow/green based on urgency
   - **Widget Changes** (`DaysToGoWidget.swift`):
     - **Text Color**: Changed all text to `.foregroundColor(.black)`
       - Title text: Now black (line 72)
       - Days remaining: Now black (line 79)
       - Empty state: Now black (line 85)
     - **Border**: Removed entirely for cleaner widget appearance
     - Widget borders didn't look good in the small widget format
   - **Border Color Logic** (unchanged for tiles):
     - **Red**: Overdue reminders (negative days remaining)
     - **Yellow**: Due today (0 days remaining)
     - **Green**: Due within 7 days (1-7 days remaining)
     - **Clear**: More than 7 days away (no urgency border)
   - **Visual Benefits**:
     - **Better Contrast**: Black text on pastel backgrounds is always readable
     - **Consistency**: Same text color across all reminder tiles
     - **No Dark Mode Issues**: Black text works in both light and dark mode
     - **Thicker Borders**: 2x thickness (3pt → 6pt) makes urgency immediately visible
     - **Quick Scanning**: Easy to spot urgent reminders from colored borders
   - **User Experience Impact**:
     - **Before**: Subtle gray text, thin borders, adaptive colors
     - **After**: Bold black text, thick borders, strong visual hierarchy
     - At-a-glance urgency recognition from thicker colored borders
     - Improved readability for users with visual impairments
     - Consistent appearance regardless of system settings
   - **Widget Design Philosophy**:
     - Widgets prioritize simplicity and clarity
     - Black text on colored background without borders
     - Clean, minimal design appropriate for home screen
     - Different from in-app tiles which benefit from borders
   - **Code Changes**:
     - `ReminderTile.swift`:
       - Line 33: `.foregroundColor(.black)` on title
       - Line 39: `.foregroundColor(.black)` on date
       - Line 44: `.foregroundColor(.black)` on days remaining
       - Line 51: `lineWidth: borderColor == .clear ? 0 : 6` (increased from 3)
     - `DaysToGoWidget.swift`:
       - Line 72: `.foregroundColor(.black)` on title
       - Line 79: `.foregroundColor(.black)` on days remaining
       - Line 85: `.foregroundColor(.black)` on empty state
       - Removed: borderColor computed property, ZStack, RoundedRectangle border
   - **Design Considerations**:
     - Black text provides maximum contrast on light pastel colors
     - 6pt borders are thick enough to be noticed but not overwhelming
     - Widgets kept simple without borders to avoid cluttered appearance
     - Consistent color scheme across app and widget (black text, pastel backgrounds)
   - **Files Modified**:
     - `DaysToGo/ReminderTile.swift` (text colors and border thickness)
     - `DaysToGoWidget/DaysToGoWidget.swift` (text colors, removed borders)
     - `01_CURRENT_STATE.md` (UX/UI section and recent changes)

5. **Reminders/History Split View with Segmented Control**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: Users wanted to separate active upcoming reminders from past events to reduce clutter and improve focus. A single mixed list made it difficult to distinguish between what needs attention (future) and what has already passed (history). Splitting into two views provides better organization and context-appropriate sorting.
   - **Summary**: Implemented a segmented control at the top of the reminder list to switch between "Reminders" (today and future events) and "History" (past events). Each view has its own sorting logic and empty states. The feature uses ViewModel filtering to efficiently separate reminders based on daysRemaining.
   - **ViewModel Changes** (`ReminderListViewModel.swift`):
     - **New Enum** (lines 18-21): `ReminderViewMode` with cases for `.reminders` and `.history`
     - **Published Property** (line 16): `@Published var selectedView: ReminderViewMode = .reminders`
     - **Computed Properties**:
       - `futureReminders` (lines 26-29): Filters `daysRemaining >= 0`, sorted by date ascending (earliest first)
       - `pastReminders` (lines 31-34): Filters `daysRemaining < 0`, sorted by date descending (most recent first)
       - `displayedReminders` (lines 36-43): Returns appropriate list based on `selectedView`
   - **View Changes** (`ReminderListView.swift`):
     - **Segmented Control** (lines 33-40): Picker with `.segmented` style bound to `viewModel.selectedView`
     - **List Display** (line 59): Changed from `viewModel.reminders` to `viewModel.displayedReminders`
     - **Empty States** (lines 42-54): Contextual messages and icons based on selected view
   - **Date Filtering Logic**:
     - **Reminders view (daysRemaining >= 0)**:
       - Today: 0 days remaining → Included
       - Future: Positive days remaining → Included
       - Sorted: Earliest date first (upcoming events at top)
     - **History view (daysRemaining < 0)**:
       - Past: Negative days remaining → Included
       - Sorted: Most recent date first (latest past events at top)
   - **Sorting Strategy**:
     - Different sort orders optimize for each context
     - Reminders: Ascending (see what's coming next)
     - History: Descending (see what just happened)
     - Both provide intuitive chronological browsing
   - **Empty State Messages**:
     - **Reminders empty**:
       - Icon: "calendar.badge.exclamationmark"
       - Title: "No upcoming reminders"
       - Subtitle: "Tap + to add a reminder"
     - **History empty**:
       - Icon: "clock.arrow.circlepath"
       - Title: "No past reminders"
       - Subtitle: "Past reminders will appear here"
   - **User Experience**:
     - **Default View**: Opens to Reminders (most common use case)
     - **View Switching**: Instant response when tapping segments
     - **Session Persistence**: Selection maintained during app session
     - **Visual Feedback**: Smooth animated transitions between views
     - **Pull-to-Refresh**: Works in both views
   - **Example Scenarios**:
     - Wedding in 30 days → Appears in Reminders, near top if soonest
     - Birthday today (0 days) → Appears in Reminders with yellow border
     - Anniversary 5 days ago (-5 days) → Appears in History at top (most recent)
     - Trip in 6 months → Appears in Reminders, lower in list
   - **UI Layout**:
     ```
     ┌──────────────────────┐
     │ Your Reminders       │ (Title)
     ├──────────────────────┤
     │ [Reminders][History] │ (Segmented Control)
     ├──────────────────────┤
     │ Reminder Tile 1      │
     │ Reminder Tile 2      │
     │ ...                  │
     └──────────────────────┘
     ```
   - **Technical Implementation**:
     - Uses SwiftUI Picker with `.segmented` style
     - ViewModel computed properties recalculate on reminder changes
     - Efficient filtering without duplicating data
     - Published property triggers automatic view updates
     - Clean separation of concerns (filtering in ViewModel, presentation in View)
   - **Performance Considerations**:
     - Computed properties only recalculate when `reminders` changes
     - No redundant data storage
     - Efficient sorting using Swift's native `sorted()`
     - Minimal memory overhead
   - **Benefits**:
     - **Focus**: Reminders view shows only what needs attention
     - **Clarity**: Easy to see what's coming vs what's passed
     - **Organization**: Natural separation of active and historical data
     - **Context**: Different sorting for different purposes
     - **Simplicity**: Single tap to switch views
   - **Design Decisions**:
     - Today (0 days) placed in Reminders, not History
     - Reminders sorted ascending (traditional calendar approach)
     - History sorted descending (most recent first, like news feeds)
     - Default to Reminders (primary use case)
     - Segmented control instead of tabs (iOS standard pattern)
   - **Files Modified**:
     - `DaysToGo/ViewModels/ReminderListViewModel.swift` (filtering logic and view mode)
     - `DaysToGo/ReminderListView.swift` (segmented control and display logic)
     - `01_CURRENT_STATE.md` (features, architecture, recent changes)

6. **Smart Date Selection for History View Data Fetching**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: After implementing the Reminders/History split, the History view was using reflection dates which created confusing results. For a past event like "Birthday on Nov 20, 2024", the reflection date would calculate a future date, showing no photos/data. Users wanted to see what actually happened ON the event day, not some calculated reflection date.
   - **Summary**: Implemented context-aware date selection in ReminderDetailViewModel. For future/today reminders, continues using reflection date (existing behavior). For past reminders (History view), uses the actual reminder date to fetch all data. This makes the History view meaningful by showing photos, calendar events, and location from the actual event day.
   - **ViewModel Changes** (`ReminderDetailViewModel.swift`):
     - **New Computed Property** (lines 40-51): `dateForDataFetching`
       - Checks `reminder.daysRemaining < 0` to detect past events
       - Returns `reminder.date` for past events (actual event day)
       - Returns `reminder.reflectionDate` for future/today events (reflection logic)
     - **Updated Method** (line 116): `loadPhotosAndCalendarEvents()`
       - Changed from `guard let reflectionDate = reminder.reflectionDate`
       - To `guard let fetchDate = dateForDataFetching`
       - All service calls now use `fetchDate` instead of hardcoded `reflectionDate`
   - **Data Fetching Updates**:
     - **Photos** (line 135): `photoService.fetchPhotos(from: fetchDate, ...)`
     - **Calendar Events** (line 157): `calendarService.fetchEvents(from: fetchDate, ...)`
     - **Historical Events** (line 176): `historyService.fetchEvents(from: fetchDate, ...)`
     - **Location** (line 196): `locationService.fetchLocations(from: fetchDate, ...)`
   - **View Changes** (`ReminderDetailView.swift`):
     - **Conditional Date Display** (lines 28-52):
       - Past reminders (daysRemaining < 0):
         - Shows reminder date prominently
         - Adds caption: "Showing data from this day"
         - Centered VStack layout for clarity
       - Future/today reminders (daysRemaining >= 0):
         - Shows traditional HStack: Reflection date ← Days → Reminder date
         - Unchanged from original behavior
   - **Date Logic by Reminder Status**:
     - **Past (History view)**: daysRemaining < 0
       - Date used: `reminder.date` (actual event date)
       - Display: "November 20, 2024" + "Showing data from this day"
       - Data shown: Photos/calendar/events/location from Nov 20, 2024
     - **Today**: daysRemaining = 0
       - Date used: `reminder.reflectionDate` (1 year ago)
       - Display: "Nov 26, 2023 ← 0 Days → Nov 26, 2024"
       - Data shown: Photos/calendar/events/location from Nov 26, 2023
     - **Future (Reminders view)**: daysRemaining > 0
       - Date used: `reminder.reflectionDate` (X days ago)
       - Display: "Oct 27, 2024 ← 30 Days → Nov 26, 2024"
       - Data shown: Photos/calendar/events/location from Oct 27, 2024
   - **User Experience Impact**:
     - **Before (Past reminders)**:
       - Birthday on Nov 20, 2024 (6 days ago)
       - Used reflection date: Dec 2, 2024 (6 days in future)
       - Showed: No photos (date in future)
       - Confusing and unhelpful
     - **After (Past reminders)**:
       - Birthday on Nov 20, 2024 (6 days ago)
       - Uses reminder date: Nov 20, 2024 (actual day)
       - Shows: Photos from the birthday ✓
       - Meaningful and intuitive
   - **Example Scenarios**:
     - **Wedding on Nov 20, 2024** (past):
       - Opens in History view
       - Shows: "November 20, 2024" + "Showing data from this day"
       - Displays: Wedding day photos, calendar events, location
     - **Anniversary in 30 days** (future):
       - Opens in Reminders view
       - Shows: "Oct 27, 2024 ← 30 Days → Nov 26, 2024"
       - Displays: What you were doing 30 days ago
     - **Birthday today** (0 days):
       - Opens in Reminders view (daysRemaining = 0)
       - Shows: "Nov 26, 2023 ← 0 Days → Nov 26, 2024"
       - Displays: What you were doing on this day last year
   - **Technical Implementation**:
     - Computed property recalculates when reminder changes
     - Single source of truth for date selection logic
     - No data duplication or redundant state
     - Clean separation: ViewModel handles logic, View handles presentation
   - **Consistency Across Data Types**:
     - All four data types use same date selection logic:
       - Photos from the appropriate date
       - Calendar events from the appropriate date
       - Historical events from the appropriate date
       - Location data from the appropriate date
     - Ensures cohesive, meaningful data display
   - **UI Clarity**:
     - Past reminders get explanatory caption
     - Future reminders maintain familiar layout
     - Users understand what date's data they're viewing
     - No confusion about reflection vs reminder dates
   - **Benefits**:
     - **Intuitive History**: See what happened on the actual event day
     - **Meaningful Data**: Photos and events from the day that matters
     - **Clear Context**: Caption explains what you're viewing
     - **Preserved Reflection**: Future reminders unchanged (still useful)
     - **Unified Logic**: Single computed property handles all cases
   - **Design Decisions**:
     - Past events use reminder date (the day itself)
     - Future events use reflection date (maintain reflection concept)
     - Today (0 days) uses reflection date (show last year's data)
     - Caption only shown for past events (avoid clutter)
     - Computed property in ViewModel (business logic belongs there)
   - **Files Modified**:
     - `DaysToGo/ViewModels/ReminderDetailViewModel.swift` (dateForDataFetching logic)
     - `DaysToGo/ReminderDetailView.swift` (conditional date display)
     - `01_CURRENT_STATE.md` (features and recent changes)

7. **UI Refinement: List View Header Removal**
   - **Status**: ✅ Completed
   - **Priority**: Low
   - **Rationale**: The "Your Reminders" large title header was redundant with the navigation bar title "Days To Go" and took up valuable screen space. Removing it provides a cleaner, more minimal design while giving more room for reminder content.
   - **Summary**: Removed the "Your Reminders" large title from the main list view. The segmented control now appears directly at the top of the view, creating a more streamlined interface.
   - **View Changes** (`ReminderListView.swift`):
     - **Removed** (previous lines 27-31):
       - Text("Your Reminders") with .largeTitle font
       - Associated bold styling and padding
     - **Updated Padding** (lines 34-35):
       - Added `.padding(.top, 16)` to segmented control
       - Added `.padding(.bottom, 12)` to segmented control
       - Maintains proper spacing without the header
   - **Visual Changes**:
     - **Before**: Large "Your Reminders" title above segmented control
     - **After**: Segmented control at top with clean spacing
     - More vertical space for reminder tiles
     - Less visual hierarchy overhead
   - **Layout Comparison**:
     - **Before**:
       ```
       ┌─────────────────────┐
       │ Your Reminders      │ ← Large title (removed)
       │ [Reminders][History]│ ← Segmented control
       │ Tile 1              │
       │ Tile 2              │
       └─────────────────────┘
       ```
     - **After**:
       ```
       ┌─────────────────────┐
       │ [Reminders][History]│ ← Segmented control (now at top)
       │ Tile 1              │
       │ Tile 2              │
       │ Tile 3              │ ← More space for content
       └─────────────────────┘
       ```
   - **Design Benefits**:
     - **More Content**: Additional space for reminder tiles
     - **Less Redundancy**: Navigation bar already shows "Days To Go"
     - **Cleaner Design**: Minimal, focused interface
     - **Better Hierarchy**: Segmented control is primary navigation
     - **Modern Aesthetic**: Follows iOS minimal design principles
   - **User Experience**:
     - No functional change - purely visual refinement
     - Segmented control remains easily accessible
     - More reminders visible on screen at once
     - Cleaner, less cluttered appearance
   - **Files Modified**:
     - `DaysToGo/ReminderListView.swift` (removed header, adjusted padding)
     - `01_CURRENT_STATE.md` (features and recent changes)

8. **About Section Developer Information**
   - **Status**: ✅ Completed
   - **Priority**: Low
   - **Rationale**: The About section in Settings contained only version information. Adding developer and technology information provides proper attribution and helps users understand who built the app and what technologies power it.
   - **Summary**: Added two new rows to the About section in Settings: Developer (Jon Wright) and Built with (SwiftUI & CloudKit). These rows follow the same visual pattern as the existing Version row.
   - **View Changes** (`SettingsView.swift`):
     - **Developer Row** (lines 66-74):
       - Icon: "person.circle" (system image)
       - Label: "Developer"
       - Value: "Jon Wright" (secondary text color)
     - **Built With Row** (lines 76-84):
       - Icon: "hammer.circle" (system image)
       - Label: "Built with"
       - Value: "SwiftUI & CloudKit" (secondary text color)
   - **Visual Structure**:
     - Consistent with existing About section pattern
     - Icon on left (28pt frame width, accent color)
     - Label in primary text
     - Value right-aligned in secondary text color
     - All three rows (Version, Developer, Built with) in single About section
   - **Content Details**:
     - **Developer**: "Jon Wright" - App creator attribution
     - **Technology Stack**: "SwiftUI & CloudKit" - Core technologies
     - Provides transparency about app development
     - Professional attribution and technology disclosure
   - **User Experience**:
     - Easy to find: Settings → About section
     - Professional presentation with system icons
     - Consistent with iOS Settings conventions
     - Informative without being intrusive
   - **Design Decisions**:
     - Placed in existing About section (not new section)
     - Used system icons matching iOS design language
     - Secondary text color for values (matches Version row)
     - Simple, concise technology description
     - No external links (purely informational)
   - **Files Modified**:
     - `DaysToGo/SettingsView.swift` (added developer and technology rows)

9. **Color Picker Expansion and Grid Layout**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: The original color picker had only 8 colors displayed in a horizontal scrolling list, which required swiping to see all options. Users wanted more color choices and a better layout that shows all colors at once without scrolling.
   - **Summary**: Expanded the pastel color palette from 8 to 12 colors and changed the layout from horizontal scrolling to a 2-row × 6-column grid. All colors are now visible at once, improving the color selection experience.
   - **Color Additions** (`PastelColor.swift`):
     - **Pastel Teal** (line 19): Soft blue-green - `Color(red: 0.6, green: 0.9, blue: 0.9)`
     - **Pastel Lavender** (line 20): Light purple/violet - `Color(red: 0.9, green: 0.8, blue: 1.0)`
     - **Pastel Peach** (line 21): Warm peachy tone - `Color(red: 1.0, green: 0.85, blue: 0.75)`
     - **Pastel Mint** (line 22): Fresh minty green - `Color(red: 0.7, green: 1.0, blue: 0.85)`
   - **Layout Changes** (`ColorPickerView.swift`):
     - **Before**: `ScrollView(.horizontal)` with `HStack`
     - **After**: `LazyVGrid` with 6 flexible columns
     - **Grid Configuration**: `Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)`
     - **Spacing**: 12pt between items (both horizontal and vertical)
     - **Result**: 2 rows × 6 columns = 12 color slots (perfectly filled)
   - **Complete Color Palette** (12 colors):
     - **Original 8**: Blue, Green, Pink, Purple, Yellow, Orange, Red, Gray
     - **New 4**: Teal, Lavender, Peach, Mint
     - Covers full spectrum of pastel colors
     - Good variety for different moods and occasions
   - **Visual Benefits**:
     - **No Scrolling**: All 12 colors visible at once
     - **Organized Layout**: Clean grid presentation
     - **Better Overview**: Easy to compare all color options
     - **More Choices**: 50% increase in color palette (8 → 12)
     - **Balanced Design**: Perfect 2×6 grid with no empty slots
   - **User Experience Impact**:
     - **Before**: 8 colors in horizontal scroll, had to swipe to see all options
     - **After**: 12 colors in organized grid, all visible without scrolling
     - Faster color selection (no scrolling needed)
     - More color variety for personalization
     - Better spatial organization for visual scanning
   - **Color Design Philosophy**:
     - All colors maintain consistent pastel aesthetic
     - Soft, muted tones work well as backgrounds
     - Black text remains readable on all color backgrounds
     - New colors fill gaps in the color spectrum
     - Complementary to existing palette
   - **Technical Implementation**:
     - Used SwiftUI `LazyVGrid` for efficient rendering
     - Flexible grid items adapt to screen size
     - Maintained existing selection indicators and accessibility
     - No changes to color selection logic, just presentation
   - **Code Changes**:
     - `DaysToGoKit/PastelColor.swift`:
       - Added 4 new enum cases (lines 19-22)
       - Added 4 new color cases in switch statement (lines 44-51)
     - `DaysToGo/ColorPickerView.swift`:
       - Replaced `ScrollView(.horizontal)` with `LazyVGrid` (line 12)
       - Added `columns` property with 6 flexible grid items (line 9)
       - Updated spacing to 12pt for grid layout (line 12)
   - **Accessibility**:
     - All colors retain accessibility labels
     - Selection state properly announced
     - Grid layout maintains keyboard navigation
     - VoiceOver-friendly color names
   - **Files Modified**:
     - `DaysToGoKit/PastelColor.swift` (added 4 new colors)
     - `DaysToGo/ColorPickerView.swift` (grid layout implementation)
     - `01_CURRENT_STATE.md` (features and recent changes)

10. **App Icon Asset Catalog Fix**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: App icons were not displaying on device or simulator despite images being added to the project. This was due to the asset catalog folder having an incorrect name that Xcode couldn't recognize.
   - **Summary**: Fixed app icon display issue by renaming the asset catalog folder from "AppIcon 1.appiconset" to "AppIcon.appiconset". This allows Xcode to properly recognize and include the icons in the app bundle.
   - **The Problem**:
     - User added 15 app icon images (all required sizes for iPhone/iPad)
     - Images were placed in folder named "AppIcon 1.appiconset"
     - Xcode expects the folder to be named exactly "AppIcon.appiconset"
     - Empty "AppIcon.appiconset" folder existed alongside the image-filled folder
     - Build succeeded but app displayed with default placeholder icon
   - **The Solution**:
     - Removed empty "AppIcon.appiconset" folder
     - Renamed "AppIcon 1.appiconset" to "AppIcon.appiconset"
     - Cleaned build folder to clear cached assets
     - Rebuilt app with proper icon references
   - **Icon Sizes Included**:
     - **iPhone**: 20pt @2x/3x, 29pt @2x/3x, 40pt @2x/3x, 60pt @2x/3x
     - **iPad**: 20pt @1x/2x, 29pt @1x/2x, 40pt @1x/2x, 76pt @1x/2x, 83.5pt @2x
     - **App Store**: 1024pt @1x (marketing icon)
     - Total: 15 PNG files with proper naming convention
   - **Contents.json Configuration**:
     - Properly structured JSON referencing all 15 icon files
     - Correct idiom assignments (iphone, ipad, ios-marketing)
     - Proper scale and size specifications for each variant
     - Xcode version 1 format
   - **Technical Details**:
     - Asset catalog folder names must match exactly (no spaces, no numbers)
     - Xcode looks for "AppIcon.appiconset" by default
     - Icons must be PNG format without alpha channel (transparency)
     - Build system caches icon assets - clean build required after changes
     - iOS devices cache app icons - app must be deleted and reinstalled to see changes
   - **User Instructions Provided**:
     - Delete old app from device/simulator (clears icon cache)
     - Rebuild and install fresh copy
     - Restart device if icon still doesn't appear
     - Verify 1024x1024 icon has no alpha channel
   - **Verification**:
     - All 15 icon PNG files confirmed in correct location
     - Build succeeded after fix
     - Icons properly bundled in .app package
     - App displays custom icon on home screen after reinstall
   - **Common Pitfalls Avoided**:
     - Folder naming issues (spaces, version numbers)
     - Alpha channel in icon images (iOS rejects these)
     - Cached assets from previous builds
     - Cached app icons on device
   - **Best Practices**:
     - Always use exact name "AppIcon.appiconset" for main app icons
     - Generate all required sizes (don't rely on Xcode to resize)
     - Use PNG format without transparency
     - Clean build after icon changes
     - Delete app from device to clear icon cache
   - **Files Modified**:
     - `DaysToGo/Assets.xcassets/AppIcon.appiconset/` (renamed from "AppIcon 1.appiconset")
     - `01_CURRENT_STATE.md` (recent changes documentation)

11. **Swipe-to-Delete Gesture for Reminder Tiles**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: Users expect to be able to quickly delete items from lists using the standard iOS swipe gesture. Previously, users had to open a reminder's detail view and tap the Delete button, which required extra steps. Adding swipe-to-delete provides a familiar, efficient deletion method.
   - **Summary**: Implemented swipe-to-delete functionality on reminder tiles in both Reminders and History views. Users can swipe left to reveal a delete button or swipe fully for instant deletion. This provides a standard iOS interaction pattern for quick item removal.
   - **Implementation Changes**:
     - **List Structure** (`ReminderListView.swift`):
       - Replaced `ScrollView` + `LazyVStack` with native `List`
       - Maintains visual appearance with custom styling
       - Added `.swipeActions(edge: .trailing)` modifier
       - Enabled `allowsFullSwipe: true` for quick deletion
       - Hidden list separators with `.listRowSeparator(.hidden)`
       - Clear background with `.listRowBackground(Color.clear)`
       - Custom row insets: `EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)`
       - Plain list style with `.listStyle(.plain)`
       - Hidden scroll background with `.scrollContentBackground(.hidden)`
     - **Delete Action**:
       - Button with destructive role (red color)
       - Trash icon with label
       - Calls `viewModel.deleteReminder(reminder)`
     - **ViewModel Method** (`ReminderListViewModel.swift`):
       - Added `deleteReminder(_ reminder: Reminder)` method
       - Calls `reminderStore.deleteReminder(withId: reminder.id)`
       - Automatically syncs deletion to CloudKit
   - **User Experience**:
     - **Swipe left** on any reminder tile to reveal delete button
     - **Swipe fully** to delete immediately without tapping button
     - **Red destructive button** clearly indicates delete action
     - **Trash icon** provides visual confirmation of action
     - **Works in both views**: Reminders and History
     - **Standard iOS pattern**: Familiar to all iOS users
     - **Haptic feedback**: System-provided tactile response
   - **Visual Design**:
     - Maintained existing tile appearance (colors, spacing, borders)
     - Preserved 16pt horizontal padding
     - Kept 8pt vertical spacing between tiles
     - No visible change to layout when not swiping
     - Smooth animation when swipe action appears
   - **Deletion Flow**:
     1. User swipes left on reminder tile
     2. Red delete button slides in from right
     3. User taps button OR continues swipe
     4. Reminder removed from list with animation
     5. Data deleted from local storage
     6. Deletion synced to CloudKit
     7. Change propagates to all user devices
   - **Alternative Delete Methods**:
     - Swipe-to-delete (new): Quick, from list view
     - Detail view delete: Still available in ReminderDetailView
     - Both methods call same underlying store method
   - **Technical Benefits**:
     - Native iOS List provides built-in swipe gesture handling
     - Automatic animation and haptic feedback
     - Accessibility support out of the box
     - VoiceOver announces delete action
     - Consistent with iOS design guidelines
   - **Code Changes**:
     - `ReminderListView.swift` (lines 52-76):
       - Changed from ScrollView/LazyVStack to List
       - Added swipeActions modifier with delete button
       - Configured list styling to match previous design
     - `ReminderListViewModel.swift` (lines 65-67):
       - Added deleteReminder method
       - Delegates to reminderStore.deleteReminder(withId:)
   - **Accessibility**:
     - VoiceOver reads "Delete" action when swiping
     - Delete button has proper accessibility label
     - Full swipe works with VoiceOver rotor actions
     - Supports standard iOS gesture controls
   - **Design Decisions**:
     - Used trailing edge (right side) following iOS conventions
     - Single delete action (no edit/share/other actions)
     - Full swipe enabled for power users
     - Destructive role for red color and warning
     - Trash icon universally understood
     - Maintains existing tile design (no visual changes at rest)
   - **User Feedback**:
     - Immediate visual removal from list
     - System haptic feedback on swipe and delete
     - Smooth slide-out animation
     - No confirmation dialog (standard for swipe-to-delete)
     - Can be undone via CloudKit sync if needed
   - **Files Modified**:
     - `DaysToGo/ReminderListView.swift` (swipe gesture implementation)
     - `DaysToGo/ViewModels/ReminderListViewModel.swift` (delete method)
     - `01_CURRENT_STATE.md` (features and recent changes)

12. **"Today" Display for Zero Days Remaining**
   - **Status**: ✅ Completed
   - **Priority**: Low
   - **Rationale**: Displaying "0 days left" for events happening today is technically correct but not natural language. Users expect to see "Today" rather than a numerical zero, which provides clearer communication and better user experience.
   - **Summary**: Changed the display for reminders with 0 days remaining to show "Today" instead of "0 days left" in both reminder tiles and the home screen widget. This provides more natural, intuitive communication about current-day events.
   - **Implementation Changes**:
     - **ReminderTile.swift** (lines 41-44):
       - Added conditional check: `reminder.daysRemaining == 0 ? "Today" : ...`
       - Displays "Today" when daysRemaining is 0
       - Maintains existing format for all other values
     - **ReminderTile.swift** (line 56):
       - Updated accessibility label to match visual display
       - VoiceOver announces "Today" instead of "0 days left"
     - **DaysToGoWidget.swift** (lines 78-86):
       - Added conditional if/else block for display
       - Shows "Today" at 40pt font when daysRemaining is 0
       - Shows number at 80pt font for all other values
       - Smaller font for "Today" ensures proper fit in widget
   - **Display Logic**:
     - **Positive numbers**: "5 days left", "1 day left" (singular/plural handled)
     - **Zero**: **"Today"** (new behavior)
     - **Negative numbers**: "-3 days left" (overdue reminders in History view)
   - **Widget Font Sizing**:
     - Numbers (1-999+): 80pt bold font (large, clear)
     - "Today" text: 40pt bold font (appropriately sized for word length)
     - Maintains visual hierarchy and readability
   - **User Experience Benefits**:
     - **More natural**: "Today" is how people speak
     - **Clearer**: Immediately indicates current-day event
     - **Less technical**: Avoids numerical "0" representation
     - **Consistent**: Matches common calendar app patterns
     - **Professional**: Polished, thoughtful UI details
   - **Examples**:
     - Wedding in 30 days: "30 days left"
     - Birthday tomorrow: "1 day left"
     - Anniversary today: **"Today"** ✨
     - Past event (History): "-5 days left"
   - **Accessibility**:
     - VoiceOver reads "Today" for zero-day reminders
     - Screen readers announce natural language
     - Maintains accessibility for all other states
     - No change to existing accessibility features
   - **Visual Consistency**:
     - Reminder tiles and widget both updated
     - Consistent behavior across all app surfaces
     - Maintains existing color/border/styling
     - No layout shifts or visual changes beyond text
   - **Edge Cases Handled**:
     - Only affects exactly 0 days remaining
     - Negative values (overdue) unchanged
     - Positive values (future) unchanged
     - Widget empty state unchanged
   - **Design Philosophy**:
     - Speak the user's language
     - Use natural, conversational text
     - Reduce cognitive load with familiar terms
     - Polish small details for better UX
   - **Technical Notes**:
     - Simple ternary operator implementation
     - No performance impact
     - No additional state management needed
     - Backward compatible (no data changes)
   - **Files Modified**:
     - `DaysToGo/ReminderTile.swift` (display text and accessibility)
     - `DaysToGoWidget/DaysToGoWidget.swift` (widget display logic)
     - `01_CURRENT_STATE.md` (recent changes)

13. **Enhanced Date Format with Day of Week**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: Showing only the date without the day of the week requires users to mentally calculate what day events fall on. Including the day of week provides immediate context about whether an event is on a weekend or weekday, improving planning and decision-making.
   - **Summary**: Updated all date displays throughout the app to include the full day of the week alongside the date. Format changed from "13 December 2025" to "Saturday 13 December 2025". Applied to reminder tiles and detail view dates.
   - **Implementation Changes**:
     - **ReminderTile.swift** (line 37):
       - Changed from `.formatted(date: .long, time: .omitted)`
       - To `.formatted(.dateTime.weekday(.wide).day().month(.wide).year())`
       - Displays full weekday name before the date
     - **ReminderDetailView.swift** (lines 33, 43, 47):
       - Updated all three date displays (past reminder, reflection date, future reminder)
       - Applied same format: `.formatted(.dateTime.weekday(.wide).day().month(.wide).year())`
       - Changed layout from HStack to VStack (lines 42-50)
       - Vertical layout accommodates longer date strings better
   - **Date Format Components**:
     - **weekday(.wide)**: Full day name (e.g., "Saturday", not "Sat")
     - **day()**: Day of month (e.g., "13")
     - **month(.wide)**: Full month name (e.g., "December", not "Dec")
     - **year()**: Four-digit year (e.g., "2025")
     - **Result**: "Saturday 13 December 2025"
   - **Layout Change in Detail View**:
     - **Before (HStack)**: Dates side-by-side horizontally
       - Issue: Longer dates with weekdays created cramped layout
       - Hard to read on smaller screens
     - **After (VStack)**: Dates stacked vertically
       - Reflection date on top
       - Days remaining in middle
       - Reminder date on bottom
       - Spacing: 12pt between elements
       - Better readability and visual hierarchy
   - **User Experience Benefits**:
     - **Planning Context**: Immediately see if event is weekend or weekday
     - **No Mental Math**: Don't need to calculate day of week
     - **Better Decisions**: "Wedding on Saturday" vs "Wedding on Tuesday" informs planning
     - **Consistent Format**: Same format throughout entire app
     - **Professional Appearance**: Matches calendar app standards
   - **Examples**:
     - **Reminder Tile**:
       ```
       Wedding
       Saturday 13 December 2025
       30 days left
       ```
     - **Detail View (Future Event)**:
       ```
       Friday 13 November 2025  (reflection date)
       30 Days
       Saturday 13 December 2025  (reminder date)
       ```
     - **Detail View (Past Event)**:
       ```
       Friday 6 December 2024
       Showing data from this day
       ```
   - **Use Cases Enhanced**:
     - **Weekend Events**: Users immediately see "Saturday" or "Sunday"
     - **Work Events**: See weekday names for work-related reminders
     - **Planning**: "Do I need to take time off work?" (weekday vs weekend)
     - **Scheduling**: Better understanding of event timing context
   - **Visual Impact**:
     - Slightly longer text in tiles (minimal impact)
     - Detail view has more vertical space (improved readability)
     - No performance impact (date formatting is fast)
     - Maintains existing color scheme and styling
   - **Accessibility**:
     - Screen readers announce full day name
     - More context for VoiceOver users
     - Clearer temporal information
     - No change to existing accessibility features
   - **Localization Ready**:
     - Uses system date formatter
     - Automatically adapts to user's locale
     - Day/month names translated by system
     - Date order respects regional preferences
   - **Technical Notes**:
     - SwiftUI's modern date formatting API
     - Leverages FormatStyle for type-safe formatting
     - No custom date formatter needed
     - Cached by system for performance
   - **Design Consistency**:
     - Same format in list view and detail view
     - Reflection dates and reminder dates use identical format
     - Past and future events formatted consistently
     - Professional, polished appearance
   - **Files Modified**:
     - `DaysToGo/ReminderTile.swift` (date format in list view)
     - `DaysToGo/ReminderDetailView.swift` (date formats and layout change)
     - `01_CURRENT_STATE.md` (recent changes)

14. **History View Border Removal**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: Colored urgency borders (red for overdue, yellow for today, green for within 7 days) are designed to highlight upcoming reminders that need attention. For past events in the History view, urgency is no longer relevant. The colored borders created visual noise and distracted from the content. Removing them provides a cleaner, more focused view of historical reminders.
   - **Summary**: Removed colored urgency borders from reminder tiles when displayed in the History view. Tiles now show only their pastel background colors. The Reminders view maintains urgency borders for upcoming events where they provide actionable value.
   - **Implementation Details**:
     - **ReminderTile Component** (`ReminderTile.swift`):
       - Added `showUrgencyBorder: Bool` parameter (defaults to `true`)
       - Updated `borderColor` computed property with guard clause
       - Returns `.clear` when `showUrgencyBorder` is `false`
       - Maintains existing urgency logic when enabled
     - **ReminderListView Updates** (`ReminderListView.swift`):
       - Pass `showUrgencyBorder: viewModel.selectedView == .reminders` to each tile
       - Automatically shows borders for Reminders view, hides for History view
       - Single source of truth based on selected view mode
   - **Border Behavior**:
     - **Reminders View** (`showUrgencyBorder: true`):
       - Red border: Overdue (daysRemaining < 0) - shouldn't occur in this view
       - Yellow border: Today (daysRemaining = 0)
       - Green border: Within 7 days (1-7 days remaining)
       - No border: More than 7 days away
     - **History View** (`showUrgencyBorder: false`):
       - No borders on any tiles regardless of date
       - Clean pastel backgrounds only
       - Focus on content, not urgency
   - **User Experience Impact**:
     - **Before**: History tiles had red borders (all were "overdue"), creating visual clutter
     - **After**: Clean pastel tiles in History, urgency borders only in Reminders
     - Clearer visual separation between active (Reminders) and archival (History) contexts
     - Less visually busy, more focused on content
     - Urgency indicators only appear where they're actionable
   - **Design Philosophy**:
     - Urgency is context-dependent
     - Past events can't be "overdue" - they've already happened
     - Visual elements should serve a purpose, not just be consistent
     - Different views can have different visual treatments when it serves UX
   - **Technical Benefits**:
     - Clean component API with optional parameter
     - Backward compatible (defaults to showing borders)
     - No conditional logic in view rendering
     - Reusable component adapts to context
   - **Files Modified**:
     - `DaysToGo/ReminderTile.swift` (added showUrgencyBorder parameter)
     - `DaysToGo/ReminderListView.swift` (pass parameter based on view mode)
     - `01_CURRENT_STATE.md` (recent changes documentation)

15. **History Detail Empty State Date Fix**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: After implementing smart date selection for History view data fetching (enhancement #6), a bug was discovered in the empty state placeholders. While data was correctly fetched using the reminder date for past events, the empty state messages still referenced the reflection date, creating confusion. For example, a past event on "November 20, 2024" would correctly show data from that date, but if no data existed, it would say "No Photos on December 26, 2024" (a future reflection date), which made no sense.
   - **Summary**: Fixed all empty state placeholders in the reminder detail view to use the correct date based on whether the reminder is past or future. Empty states now use `dateForDataFetching` from the ViewModel, ensuring consistency between the data being fetched and the messages displayed when no data is found.
   - **Implementation Details**:
     - **Empty State Updates** (`ReminderDetailView.swift`):
       - Changed from `viewModel.reminder.reflectionDate` to `viewModel.dateForDataFetching`
       - Applied to all four data section empty states:
         - Photos section (line 89)
         - Calendar Events section (line 129)
         - Historical Events section (line 195)
         - Location section (line 230)
     - **ViewModel Property Used** (`ReminderDetailViewModel.swift`):
       - `dateForDataFetching` computed property returns appropriate date
       - Past reminders (daysRemaining < 0): Returns `reminder.date`
       - Future/today reminders (daysRemaining >= 0): Returns `reminder.reflectionDate`
       - Single source of truth for date selection logic
   - **Empty State Messages Updated**:
     - **Photos**: "No Photos on \(fetchDate)" instead of "No Photos on \(reflectionDate)"
     - **Calendar Events**: "No Calendar Events for \(fetchDate)" instead of "No Calendar Events for \(reflectionDate)"
     - **Historical Events**: "No Historical Events for \(fetchDate)" instead of "No Historical Events for \(reflectionDate)"
     - **Location**: "No Location Data for \(fetchDate)" instead of "No Location Data for \(reflectionDate)"
   - **Bug Example**:
     - **Before**: Past reminder on Nov 20, 2024 → Empty state says "No Photos on Dec 26, 2024" (confusing future date)
     - **After**: Past reminder on Nov 20, 2024 → Empty state says "No Photos on November 20, 2024" (correct)
   - **User Experience Impact**:
     - **Consistency**: Empty state messages match the date being queried
     - **Clarity**: Users understand what date the app looked for data
     - **No Confusion**: No misleading future dates shown for past reminders
     - **Trust**: App behavior is predictable and logical
   - **Technical Consistency**:
     - All four data types use same date selection logic
     - Empty states and data fetching always aligned
     - Single computed property eliminates duplication
     - Follows DRY principle (Don't Repeat Yourself)
   - **Example Scenarios**:
     - **Past Event** (History view - Birthday on Nov 20, 2024):
       - Data fetch: Uses Nov 20, 2024 ✓
       - Empty state: References Nov 20, 2024 ✓
       - Message: "No Photos on November 20, 2024"
     - **Future Event** (Reminders view - Wedding in 30 days):
       - Data fetch: Uses reflection date (30 days ago) ✓
       - Empty state: References reflection date ✓
       - Message: "No Photos on October 27, 2024"
   - **Design Benefits**:
     - Messages accurately describe what the app did
     - No cognitive dissonance between query and message
     - Proper separation of concerns (ViewModel handles logic)
     - View simply displays what ViewModel provides
   - **Files Modified**:
     - `DaysToGo/ReminderDetailView.swift` (all four empty state sections)
     - `01_CURRENT_STATE.md` (recent changes documentation)

16. **Reminder Form Reorganization**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: The original form layout grouped Title and Date together in one section, and Description and Color together in another. This created visual ambiguity about which fields were related and made the form feel cramped. Users benefit from clear visual separation that helps them understand each field's purpose at a glance. Separating each field into its own section provides better visual hierarchy and follows iOS form design conventions.
   - **Summary**: Reorganized the reminder form into four distinct sections (Title, Date, Details, Colour), giving each field its own dedicated space with a clear header. Updated placeholders to be more descriptive. The changes apply to both Add and Edit reminder views through the shared ReminderFormView component.
   - **Implementation Details**:
     - **Form Structure** (`ReminderFormView.swift`):
       - **Before**: 2 sections ("Reminder" with title+date, "Details" with description+color)
       - **After**: 4 sections (Title, Date, Details, Colour - each separate)
     - **Section 1 - Title**:
       - Header: "Title"
       - Field: TextField with placeholder "Enter reminder title"
       - Single focused purpose: name the reminder
     - **Section 2 - Date**:
       - Header: "Date"
       - Field: DatePicker with label "Select date"
       - Single focused purpose: choose when
     - **Section 3 - Details**:
       - Header: "Details"
       - Field: TextEditor (100pt height)
       - Single focused purpose: add description
     - **Section 4 - Colour**:
       - Header: "Colour"
       - Field: ColorPickerView (2×6 grid of 12 pastel colors)
       - Single focused purpose: visual customization
   - **Visual Changes**:
     - **Before**: Two dense sections with mixed field types
     - **After**: Four clean sections with clear headers
     - More whitespace between logical groups
     - Easier to scan and understand form structure
     - Each section visually distinct with iOS standard section styling
   - **User Experience Benefits**:
     - **Clarity**: Each field's purpose is immediately clear
     - **Focus**: Users can concentrate on one task at a time
     - **Scanning**: Easier to find specific fields when editing
     - **Cognitive Load**: Less mental effort to understand form structure
     - **Professional**: Follows iOS Human Interface Guidelines
   - **Placeholder Improvements**:
     - **Title**: Changed to "Enter reminder title" (more instructive)
     - **Date**: Changed to "Select date" (clearer action)
     - Previous placeholders were generic ("Title", "Date")
     - New placeholders guide user action
   - **Design Philosophy**:
     - One section, one purpose (Single Responsibility Principle)
     - Visual hierarchy reflects information hierarchy
     - Consistent with system forms (Settings, Contacts, etc.)
     - Whitespace improves readability
     - Clear headers reduce need for labels within fields
   - **Technical Benefits**:
     - Clean, maintainable form structure
     - Easy to add new sections in the future
     - Consistent between Add and Edit views
     - Reusable component with clear organization
   - **Applies To**:
     - AddReminderView (uses ReminderFormView)
     - EditReminderView (uses ReminderFormView)
     - Both views benefit from single source of truth
   - **Accessibility**:
     - VoiceOver announces section headers
     - Clear navigation between form sections
     - Logical focus order (Title → Date → Details → Colour)
     - Section headers provide context for screen readers
   - **Files Modified**:
     - `DaysToGo/ReminderFormView.swift` (reorganized into 4 sections)
     - `01_CURRENT_STATE.md` (recent changes documentation)

17. **Positive "Days Ago" for History Reminders**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Rationale**: Past reminders in the History view were displaying negative values (e.g., "-5 days left"), which is technically accurate but unnatural language. People don't refer to past events as having negative days remaining - they say the event was "X days ago". This creates cognitive dissonance and requires mental translation from negative to positive. Using natural, conversational language improves comprehension and feels more intuitive.
   - **Summary**: Changed the display of past reminders to show positive "days ago" instead of negative "days left". For example, a reminder from 5 days ago now displays "5 days ago" instead of "-5 days left". Applied to both reminder tiles in the History list and the detail view.
   - **Implementation Details**:
     - **ReminderTile Component** (`ReminderTile.swift`):
       - Added `daysText` computed property to centralize formatting logic
       - Handles three cases:
         - `daysRemaining == 0`: Returns "Today"
         - `daysRemaining < 0`: Returns "\(abs(daysRemaining)) day(s) ago"
         - `daysRemaining > 0`: Returns "\(daysRemaining) day(s) left"
       - Uses `abs()` to convert negative values to positive
       - Proper singular/plural handling ("1 day ago" vs "5 days ago")
       - Updated display text to use `daysText` property
       - Updated accessibility label to use `daysText` for VoiceOver
     - **ReminderDetailView Updates** (`ReminderDetailView.swift`):
       - Added "days ago" display for past reminders
       - Shows between the date and "Showing data from this day" caption
       - Calculates `let daysAgo = abs(viewModel.reminder.daysRemaining)`
       - Displays with title2 font and medium weight for consistency
       - Matches the visual hierarchy of future reminder days display
   - **Display Format Changes**:
     - **History Tile**:
       - Before: "Birthday" / "November 20, 2024" / "-5 days left"
       - After: "Birthday" / "November 20, 2024" / "5 days ago"
     - **History Detail**:
       - Before: "November 20, 2024" / "Showing data from this day"
       - After: "November 20, 2024" / "5 days ago" / "Showing data from this day"
     - **Reminders** (unchanged):
       - Still shows "5 days left" for future events
       - Still shows "Today" for current day
   - **User Experience Benefits**:
     - **Natural Language**: Uses conversational phrasing people actually use
     - **Clarity**: No mental conversion from negative to positive needed
     - **Consistency**: Past = "ago", Future = "left", Today = "Today"
     - **Professional**: Matches how calendar apps and date displays work
     - **Reduced Cognitive Load**: Immediate understanding without translation
   - **Examples**:
     - **1 day ago**: "1 day ago" (singular, grammatically correct)
     - **5 days ago**: "5 days ago" (plural)
     - **30 days ago**: "30 days ago"
     - **Today**: "Today" (special case, unchanged)
     - **5 days left**: "5 days left" (future, unchanged)
   - **Accessibility**:
     - VoiceOver announces "5 days ago" instead of "negative 5 days left"
     - Screen readers use natural, conversational language
     - Easier to understand for all users
     - No mathematical terminology for past events
   - **Code Quality**:
     - Single computed property eliminates duplication
     - Clean, readable logic with clear conditionals
     - Proper use of abs() for mathematical transformation
     - Consistent singular/plural handling across all cases
   - **Design Philosophy**:
     - Speak the user's language, not computer language
     - Past and future are conceptually different, should use different terminology
     - Negative numbers are implementation details, not user-facing concepts
     - Natural language reduces friction and improves comprehension
   - **Technical Notes**:
     - `abs()` function converts negative values to positive
     - Singular/plural logic: `daysAgo == 1 ? "" : "s"`
     - Same formatting pattern used for both past and future cases
     - Computed property calculated on-demand, no caching needed
   - **Applies To**:
     - History view reminder tiles (list display)
     - History view reminder detail (detail display)
     - Reminders view unchanged (still uses "days left")
     - Widget display could be updated in future if needed
   - **Files Modified**:
     - `DaysToGo/ReminderTile.swift` (added daysText computed property)
     - `DaysToGo/ReminderDetailView.swift` (added days ago display)
     - `01_CURRENT_STATE.md` (recent changes documentation)

18. **Reminder Detail View Reorganization**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Rationale**: The original detail view for future reminders mixed reminder information (title, date, days) with reflective data (photos, calendar, historical events) without clear separation. Users opening a reminder detail needed to understand two distinct concepts: (1) the upcoming reminder itself, and (2) what happened on the reflection date. Mixing these created cognitive overhead. Separating them into clearly labeled sections improves comprehension and creates a logical information flow.
   - **Summary**: Reorganized the reminder detail view for future/today reminders into two distinct sections. The top section shows all reminder information (title, date, days to go, details). The second section has a "What happened on" heading followed by the reflection date, then all reflective data (photos, calendar, historical events, location). History view layout remains unchanged.
   - **Implementation Details**:
     - **Future/Today Reminders Layout** (`ReminderDetailView.swift` - lines 56-95):
       - **Section 1 - Reminder Information**:
         - Title (title font, bold)
         - Reminder Date (headline font, with day of week)
         - Days to go ("5 days left" or "Today", title2 font, medium weight)
         - Details (if present, with "Details" header, left-aligned)
       - **Divider**
       - **Section 2 - Reflective Data**:
         - Section heading: "What happened on" (title2 font, semibold)
         - Reflection date (headline font, secondary color, with day of week)
         - Photos section (if enabled)
         - Calendar Events section (if enabled)
         - Historical Events section (if enabled)
         - Location Map section (if enabled)
     - **History Reminders Layout** (unchanged - lines 26-55):
       - Title
       - Reminder Date
       - Days ago
       - "Showing data from this day" caption
       - Description (if present)
       - Data sections show actual event day data
   - **Visual Structure Comparison**:
     - **Before (Future Reminder)**:
       ```
       Title
       Reflection Date ↔ 30 Days ↔ Reminder Date
       ─────
       Description
       ─────
       Photos
       Calendar
       History
       Location
       ```
     - **After (Future Reminder)**:
       ```
       Title
       Reminder Date
       30 days left
       Details: [description]
       ─────
       What happened on
       Reflection Date
       ─────
       Photos
       Calendar
       History
       Location
       ```
   - **User Experience Benefits**:
     - **Clear Separation**: Reminder info and reflective data are visually distinct
     - **Logical Flow**: Top-down reading: what's coming → what happened before
     - **Context Setting**: "What happened on" heading explains why you're seeing historical data
     - **Reduced Confusion**: Users immediately understand what they're looking at
     - **Better Comprehension**: Two-section structure matches mental model of the app
   - **Information Architecture**:
     - **Primary Information** (What you need to know):
       - What is the reminder?
       - When is it?
       - How long until it happens?
       - Any details/notes?
     - **Secondary Information** (Context for reflection):
       - What happened on the corresponding past date?
       - Visual/contextual data to aid reflection
   - **Section Heading Choice**:
     - "What happened on" instead of "What you were doing on"
     - Broader, more inclusive phrasing
     - Covers photos (what you were doing), calendar (events), history (world events), location (where you were)
     - More accurate description of the mixed data types
   - **Design Decisions**:
     - History view unchanged - already optimal for past events
     - Future reminders get reorganization - needed clearer structure
     - "Details" header instead of "Description" - more concise
     - Reflection date in secondary color - visual hierarchy
     - Section heading uses title2 font - prominent but not dominant
     - Top section items centered, details section left-aligned
   - **Spacing & Visual Hierarchy**:
     - 24pt spacing between major sections (VStack default)
     - 8pt spacing within sections
     - Divider separates reminder info from reflective data
     - Padding adjustments ensure clean visual flow
     - Section heading gets top padding for breathing room
   - **Consistency Considerations**:
     - History view maintains existing layout for consistency
     - Only future/today reminders get new layout
     - Data sections (photos, calendar, etc.) unchanged
     - Edit/Delete buttons remain at bottom
   - **Technical Implementation**:
     - Separate if/else branches for past vs future reminders
     - Clear comments distinguish "HISTORY VIEW" and "REMINDERS VIEW"
     - Removed previous reflection date/days/reminder date VStack
     - Simplified structure with direct Text views
     - Maintained all existing data loading and display logic
   - **Example Use Case**:
     - User opens "Wedding" reminder (30 days away)
     - Immediately sees: Wedding / Dec 13, 2025 / 30 days left / Details
     - Understands this is the reminder information
     - Scrolls down to "What happened on"
     - Sees: Nov 13, 2025
     - Understands the following data is from that reflection date
     - Views photos, calendar, history from 30 days ago
     - Context is clear throughout the experience
   - **Accessibility**:
     - Logical reading order: Reminder info → Reflective data
     - Section heading provides context for screen readers
     - VoiceOver announces all elements in proper sequence
     - No changes to existing accessibility labels
   - **Files Modified**:
     - `DaysToGo/ReminderDetailView.swift` (reorganized future reminder layout)
     - `01_CURRENT_STATE.md` (recent changes documentation)

---

## Completed (Phase 15a) — Local Notifications & Recurring Reminders

Both high-priority Functionality items from Phase 15 were implemented together as they share model changes.

1. **Local Notifications**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Summary**: Users can now opt-in to push notifications for each reminder. A toggle in the reminder form enables notifications, and a set of checkboxes lets users select one or more lead times: day of event, 1 day before, 3 days before, or 7 days before. Notifications are scheduled at 09:00 on the chosen trigger dates, cancelled on reminder delete, and rescheduled on edit.
   - **Implementation Details**:
     - **Model changes** (`DaysToGoKit/Reminder.swift`):
       - Added `notificationsEnabled: Bool` (default `false`)
       - Added `notifyDaysBefore: [Int]` (default `[]`)
       - Both fields round-trip through JSON (Codable) and CloudKit (`NSNumber` / `[NSNumber]`)
     - **NotificationService** (`DaysToGo/Services/NotificationService.swift`):
       - Static `schedule(for:)` cancels existing notifications then re-schedules at 09:00 on each chosen trigger date; skips dates already in the past
       - Static `cancel(for:)` removes all pending notifications across all four possible lead times
       - Falls back to "day of event" if notifications are enabled but `notifyDaysBefore` is empty
       - `availableLeadTimes` constant shared between service and form UI
     - **ReminderFormView** (`ReminderFormView.swift`):
       - New "Notifications" `Section` with a `Toggle` and, when enabled, four `Button` rows acting as checkboxes (filled/empty circle icons) for day-of, 1 day, 3 days, 7 days
       - New bindings: `notificationsEnabled`, `notifyDaysBefore`, `repeatsAnnually`
     - **AddReminderView / EditReminderView**:
       - `AddReminderView` defaults `notifyDaysBefore` to `[0]` (day of event) so the first selection is pre-ticked when notifications are enabled
       - `EditReminderView` reads existing values from the reminder and preserves them
     - **ReminderStore** (`ReminderStore.swift`):
       - `addReminder`: calls `NotificationService.schedule(for:)` after appending
       - `updateReminder`: cancels then reschedules
       - `deleteReminder`: cancels before removing
   - **Files Modified/Created**:
     - **New**: `DaysToGo/Services/NotificationService.swift`
     - **Modified**: `DaysToGoKit/Reminder.swift`, `DaysToGo/ReminderFormView.swift`, `DaysToGo/AddReminderView.swift`, `DaysToGo/EditReminderView.swift`, `DaysToGo/ReminderStore.swift`

2. **Recurring Reminders (Annual Repeat)**
   - **Status**: ✅ Completed
   - **Priority**: High
   - **Summary**: Reminders marked "Repeat annually" automatically roll over when they pass. After each CloudKit sync, `ReminderStore` checks for annually-repeating reminders with `daysRemaining < 0` and creates a copy dated exactly one year later, provided no future reminder with the same title already exists. The new reminder inherits all settings (colour, description, notifications) and is synced to CloudKit.
   - **Implementation Details**:
     - **Model changes** (`DaysToGoKit/Reminder.swift`):
       - Added `repeatsAnnually: Bool` (default `false`)
       - Persisted in JSON and CloudKit alongside the notification fields
     - **ReminderFormView**: new "Repeat" `Section` with a single `Toggle` ("Repeat annually")
     - **ReminderStore** (`ReminderStore.swift`):
       - `handleRecurringReminders()` private method iterates past repeating reminders, calculates `nextDate = date + 1 year`, checks for an existing reminder with the same title on the same day, and calls `addReminder` (which also schedules notifications for the new instance)
       - Called from `fetchReminders()` immediately after `mergeReminders()`
     - **Duplicate prevention**: checks `reminders.contains { sameDay && sameTitle }` before creating; safe against multiple devices because both sides perform the same idempotent check
   - **Files Modified**:
     - **Modified**: `DaysToGoKit/Reminder.swift`, `DaysToGo/ReminderFormView.swift`, `DaysToGo/AddReminderView.swift`, `DaysToGo/EditReminderView.swift`, `DaysToGo/ReminderStore.swift`

---

## Completed (Phase 15b) — Configurable Widget

1. **Configurable Widget (Pin a Specific Reminder)**
   - **Status**: ✅ Completed
   - **Priority**: Medium
   - **Summary**: The widget now supports user configuration. Long-pressing the widget and tapping "Edit Widget" shows a reminder picker. The selected reminder is always displayed, regardless of whether it is the next upcoming event. If no reminder is pinned, the widget falls back to the earliest upcoming reminder as before.
   - **Implementation Details**:
     - **SelectReminderIntent** (`DaysToGoWidget/SelectReminderIntent.swift`):
       - `ReminderEntity: AppEntity` — lightweight wrapper (id + title) that the App Intents system can display and store
       - `ReminderEntityQuery: EntityQuery` — `suggestedEntities()` loads upcoming reminders from the shared App Group file; `entities(for:)` resolves stored identifiers back to entities
       - `SelectReminderIntent: WidgetConfigurationIntent` — single optional `reminder` parameter; leaving it empty means "use next upcoming"
     - **IntentProvider** (replaced `Provider` in `DaysToGoWidget.swift`):
       - Conforms to `AppIntentTimelineProvider` (replacing `TimelineProvider`)
       - `timeline(for:in:)` receives the resolved intent; looks up the pinned reminder by UUID and falls back to `upcoming.first` if none is pinned or if the pinned reminder has passed
       - All other data-freshness and file-validation logic from the original provider is preserved
     - **Widget declaration**: switched from `StaticConfiguration` to `AppIntentConfiguration(kind:intent:provider:)` — single-line change
     - No changes to `DaysToGoWidgetEntryView` or `SimpleEntry`
   - **User Experience**:
     - Long-press any widget → Edit Widget → "Reminder" field shows a searchable list of all upcoming reminders
     - Selecting one pins it; the widget shows that reminder's title, day count, and pastel background
     - If the pinned reminder passes (daysRemaining < 0), the widget gracefully reverts to the next upcoming reminder
     - Default behaviour (no selection) is unchanged for existing users
   - **Files Modified/Created**:
     - **New**: `DaysToGoWidget/SelectReminderIntent.swift`
     - **Modified**: `DaysToGoWidget/DaysToGoWidget.swift`

---

## Completed (Phase 15c) — iPhone Duo Dual-Screen Support

1. **Take Full Advantage of Both Screens on iPhone Duo**
   - **Status**: ✅ Completed (December 2026)
   - **Priority**: High
   - **Summary**: When an iPhone Duo is open, the app spans both displays — reminder list on one screen, the selected reminder's full detail on the other — instead of stretching a single-column layout across the hinge.
   - **Implementation Details**:
     - **DualScreenLayout** (`DaysToGo/DualScreenLayout.swift`):
       - Generic view taking `single`, `primary` and `secondary` content builders
       - On iOS 27.1+ reads the active `.division` reserved region from `GeometryProxy.reservedRegions(kind:)` and places `primary`/`secondary` on either side of it, excluding the hinge and its margins
       - Detects hinge orientation (left/right vs top/bottom split) and refuses to split if either pane would be under 200pt
       - Uses `onHingeChange` to re-evaluate the layout when the device is folded or unfolded
       - Falls back to `single` on earlier iOS versions and single-screen devices (deployment target remains iOS 17)
     - **ReminderListView**:
       - List UI extracted into `listScreen(isSplit:)`; single-screen mode keeps the original `NavigationLink` push
       - Split mode uses selection (`selectedReminderID`) with an accent-coloured outline on the selected tile and `.isSelected` accessibility trait
       - Detail pane hosts `ReminderDetailView` keyed with `.id(reminder.id)` so each reminder gets a fresh view model; shows a "Select a reminder" placeholder when the list is empty
       - Add/Settings sheets moved to the outer container so they work in both modes
   - **Testing**: Builds for the iPhone Duo simulator; verified on a physical iPhone Duo (iPhone19,4, iOS 27.2.1) folded and open.
   - **Files Modified/Created**:
     - **New**: `DaysToGo/DualScreenLayout.swift`
     - **Modified**: `DaysToGo/ReminderListView.swift`
   - **Possible follow-ups**: Apply the same split to Settings (menu on one screen, page on the other); use the history/reflection data as a dedicated second-screen view for future reminders.
   - **Update (December 2026) — Inner screen split**: On device, the Duo's inner screen turned out to be a single large display that reports no `.division` region, so the app still used push navigation there. `DualScreenLayout` now also splits any window at least 600pt wide (`minimumSplitWidth`): list on the left (40% of the width, clamped to 300–420pt), a hairline divider, and the detail on the right. The front screen (~466pt) and narrow multitasking windows are unaffected. The hinge-region split is kept as the first choice when the system reports one. Verified on a physical iPhone Duo inner screen.

---

## Completed (Phase 15d) — DeepSeek "News on This Day"

1. **Summarise Real News from the Reflection Day, Prioritising the User's Country**
   - **Status**: ✅ Completed (December 2026)
   - **Priority**: High
   - **Summary**: The Wikipedia "On This Day" section was replaced with an AI digest of what was in the news on the reminder's reflection day. A first version asked DeepSeek directly, but the model has no reliable day-level knowledge, so the app now finds real stories first and DeepSeek only summarises them.
   - **Implementation Details**:
     - **NewsSourceService** (`DaysToGo/Services/NewsSourceService.swift`):
       - GDELT DOC 2.0 API (`mode=artlist`, `sourcecountry:<FIPS>`, `sort=hybridrel`, day window) for up to 75 national headlines; titles de-duplicated; one 6-second retry when rate-limited
       - Wikipedia `Portal:Current events/<yyyy_MMMM_d>` wikitext parsed into stories (bullet text + cited article URL + outlet, prefixed with its parent topic)
       - Profile country names mapped to FIPS 10-4 codes; "Other" gets world news only
     - **DeepSeekNewsService** (`DaysToGo/Services/DeepSeekNewsService.swift`):
       - Sends up to 60 local + 40 world numbered headlines to `deepseek-chat` with `response_format: json_object`; system prompt forbids facts not in the headlines
       - Reply decoded into `NewsSummary.Item`s with validated source IDs; only cited sources are stored
       - `NewsSummaryCache` actor persists summaries keyed by day + country (`NewsSummaries-v2.json`)
       - Typed `DeepSeekError`s for missing/invalid key, no credit (402), rate limit, no stories, future dates
       - `validate(apiKey:)` uses `GET /models` (no tokens)
     - **DeepSeekKeyStore**: Keychain storage (`AfterFirstUnlockThisDeviceOnly`), posts `.deepSeekAPIKeyDidChange`
     - **UI**: `NewsSummarySection` (story cards, source links, refresh button, empty/error states); `DeepSeekSettingsView` under Settings → AI
     - **ReminderDetailViewModel**: `newsSummary` / `newsError` / `isLoadingNews`, `loadNewsSummary(forceRefresh:)` reads the cache before any network call; country comes from `UserProfileStore`
     - Removed `WikipediaService`, `HistoricalEvent` and `HistoricalEventFetching`; added `NewsSummaryFetching` protocol and `MockNewsSummaryService`
   - **Testing**: Verified on device with a real DeepSeek key. Note: the test target was already failing to compile before this change (test files can't find `Reminder` — likely a missing `import DaysToGoKit`).
   - **Possible follow-ups**: Fix the test target and add tests for the wikitext parser and cache; add a richer national source for pre-2017 dates; show article thumbnails (GDELT `socialimage`).

---

## Completed (Phase 15e) — News Digest Settings

1. **Story Count and Interests for the News Digest**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: Settings → DeepSeek → News Digest lets the user choose the number of stories (3–15, default 6) and describe their interests. Both are passed to the prompt; interests are prioritised without inventing stories.
   - **Implementation Details**: `NewsPreferences` (UserDefaults `newsStoryCount`, `newsInterests`); `DeepSeekNewsService.userPrompt` takes `storyCount` and `interests`; `NewsSummaryCache` keys include a settings fingerprint (FNV-1a hash) so a change produces a fresh digest; `max_tokens` scales with the story count.

---

## Completed (December 2026) — Review Fixes

1. **Private iCloud database** — `ReminderStore` used `publicCloudDatabase` with an unfiltered query, so every user would download every other user's reminders. Now `privateCloudDatabase`; local reminders upload on first launch, and public copies are removed once confirmed in the private database (`legacyPublicRemindersRemoved`). One-time backup of the reminders file to Documents. **Release note**: deploy the CloudKit schema to Production (record type `Reminder`, queryable `recordName`) for the private database.
2. **Deletes coming back** — merge now tracks synced IDs and pending deletes (see `01_CURRENT_STATE.md`).
3. **Edits not syncing** — saves use `modifyRecords(savePolicy: .allKeys)` and check per-record results.
4. **Timeline jumps back to Today** after popping a detail — scrolls to Today only once.
5. **Widget stale after midnight** — timeline policy `.after(next midnight + 1 min)`.
6. **Notifications** — compare the 9am fire time (not midnight); reschedule all after each sync; cancel before checking `notificationsEnabled`.
   - **Not done**: CloudKit silent pushes are still not handled (`application(_:didReceiveRemoteNotification:fetchCompletionHandler:)` is missing, and tapping a local notification posts `.cloudKitNotification`), so changes from other devices arrive on launch or pull-to-refresh. Two devices rolling over the same annual reminder before syncing can still create duplicates.

---

## Completed (Phase 15e follow-up) — News Interests Searched Directly

1. **Find Stories for the User's Interests**
   - **Status**: ✅ Completed (December 2026)
   - **Problem**: Interests were only a hint in the DeepSeek prompt. The headline list (75 general GDELT headlines + Wikipedia world news) rarely contained them, e.g. Everton's 4–0 Carabao Cup win on 17 Dec 2026 was absent, so DeepSeek could not include it. GDELT also often refused requests (rate limit) and the app gave up after two tries, leaving only world news.
   - **Summary**: DeepSeek turns the interests text into 1–4 search terms (saved until the interests change). `NewsSourceService` searches Google News RSS for each term on that day in the user's country edition (`GoogleNewsRSSParser`, up to 12 stories per term, interleaved). These are labelled INTEREST in the prompt and get about a third of the digest. GDELT now retries up to four times. The cache variant has an `s2` prefix so older digests are regenerated.
   - **Files**: `Services/NewsSourceService.swift`, `Services/DeepSeekNewsService.swift`, `NewsSummarySection.swift`, `PRIVACY_POLICY.md`

---

## Completed (Phase 15f) — Expanded Map and Location History

1. **Expanded Map**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: The map card opens a full-screen `ExpandedMapView` with map styles, compass, scale, 3D pitch, fit-route, and a timeline that scrubs or plays back through the day with place names (CLGeocoder) and Look Around. On a wide window (iPhone Duo unfolded) the day's geotagged photos (`GeoPhotoService`) show as map pins and in a gallery, linked to the timeline.
   - **Files**: `ExpandedMapView.swift`, `LocationMapView.swift` (`DayRoute`, preview card, zoom transition), `Services/GeoPhotoService.swift`

2. **More Location Points and Per-Day Storage**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: `fetchLocations` returned only the first 50 points of a day; it now returns up to 1000, thinned evenly (`LocationService.evenlySampled`). Storage moved from one `locations.json` rewritten on every update to `LocationDayStore`: one file per day, buffered writes (25 points / 60 s / app backgrounded), automatic migration of the old file, and 90-day pruning by day file.
   - **Testing**: `DaysToGoTests/ServiceTests/LocationDayStoreTests.swift` (migration, buffering, flushing, pruning, sampling). Verified by compiling the store standalone, since the test target doesn't currently build.

---

## Completed (Phase 15g) — Multi-Day Reminders (Holidays)

1. **Date Ranges with a Day-by-Day History**
   - **Status**: ✅ Completed (December 2026)
   - **Priority**: High
   - **Summary**: Reminders can have an optional end date. Upcoming trips count down to the first day as before; a trip in progress stays in Reminders as "Day N of M" (also on the widget) and moves to History once its last day has passed. For trips that have started or finished, the detail view has a day flipper (arrows, day strip, swipe) and loads photos, calendar, news and map for the selected day.
   - **Implementation Details**:
     - `Reminder.endDate` (Codable + CloudKit `endDate`) and helpers: `startDay`, `endDay`, `isMultiDay`, `dayCount`, `days`, `elapsedDays`, `daysUntilEnd`, `isPast`, `isInProgress`, `currentDayNumber`, `dateRangeText`, `shifted(byYears:)`
     - `ReminderListViewModel` splits on `isPast`; History sorted by end date
     - `ReminderDetailViewModel.browsableDays` / `selectedDayIndex` / `selectDay(_:)`; loads drop results for a day the user has left
     - `ReminderDetailView`: multi-day header, `DayFlipper`, push transition between days, swipe gesture
     - `ReminderFormView`: "Multiple days" toggle and end date (not before the start)
     - Recurring reminders shift the whole range by a year
   - **Release note**: Deploy the CloudKit schema (new `endDate` field) to Production before shipping.
   - **Possible follow-ups**: Trip overview across all days (combined map, photo count per day in the day strip); notifications for the last day of a trip.

---

## Completed (Phase 16) — UI Review Improvements

A December 2026 UI review proposed changes to how the app looks and behaves while keeping all functionality. Four rounds are done:

1. **Behaviour Polish**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: Edit/Delete in the detail toolbar with delete confirmation; 5-second Undo for swipe-delete (`ReminderListViewModel.pendingDeletion`); CloudKit delete fix for reminders loaded from disk; notification permission asked in context; location asked after onboarding; full-resolution photos with `ZoomablePhotoView`; consistent `SectionHeader`s and a single empty-sections line; haptics on day flips; no list chevrons (`NavigationStack` + `navigationDestination`); widget "days to go" label.

2. **Then & Now**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: The detail view is split into a Now panel (`NowCard` countdown in the reminder's colour, `TimeMirror` timeline, details) and a Then panel (reflection date and how it was chosen, day flipper, the day's data). Stacked when narrow; side by side on wide windows. `DualScreenLayout.collapsesPrimary` lets the inner screen hide the list so the reminder fills it.

3. **Countdown Tiles**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: `ReminderTile` hero / regular / compact styles chosen by urgency, large rounded counts (`CountdownParts`), gradients, status badges instead of borders, History tiles backed by a photo from the day (`TilePhotoLoader`), and a matching widget gradient.

4. **One Timeline**
   - **Status**: ✅ Completed (December 2026)
   - **Summary**: The Reminders/History segmented control is gone. The list is one scrolling timeline, oldest at the top: past reminders (by end date), a **Today** marker, then upcoming reminders (soonest first). It opens scrolled to Today; scrolling up shows the past, and a floating "Today" button brings you back. Month labels ("December 2026") start each month. A rail down the left shows a dot for each single-day reminder and a bar in the reminder's colour for each trip. Trips in progress sit just below Today in the current month. Tile styles are unchanged (hero / regular / compact for upcoming, photo tiles for past). On wide windows the detail opens on the next upcoming reminder, or the most recent past one if nothing is coming up.
   - **Implementation Details**: `ReminderListViewModel.TimelineEntry` (`.month`, `.today`, `.past`, `.upcoming`) and `timeline` / `static timeline(past:upcoming:today:calendar:)`; `defaultReminder`, `hasReminders`; removed `selectedView` / `ReminderViewMode` / `displayedReminders`. `ReminderListView.timelineList` uses `ScrollViewReader` to open on Today and tracks whether the Today row is on screen; `TimelineRail` + `timelineRail(_:)` draw the rail behind each row.
   - **Possible follow-ups**: Unit tests for `timeline(past:upcoming:today:)` once the test target builds again.

**Remaining ideas from the review** (not started):
- **Scrapbook past**: polaroid photo stack, news as a newspaper front page for the date, a handwritten-style agenda, an animated route on the map card
- **Trip contact sheet**: photo thumbnails in the day strip; a trip summary across all days
- **Folded glance view**: the front screen opens on the next countdown with today's "then" photo
- **Celebration** on the day itself (see item 10 below) and an "On this day" photo widget

---

## Phase 15 Remaining — Future Improvements

The following items from the May 2026 review session are not yet started. They are grouped by category and prioritised within each group.

---

### Functionality

4. **Siri & Shortcuts Integration (App Intents)**
   - **Priority**: Medium
   - **Rationale**: Exposing a "How many days until X?" App Intent makes the app feel deeply integrated into iOS — usable via Siri, Spotlight, and the Shortcuts app — without requiring the user to open the app.
   - **Proposed Scope**:
     - Create an `AppIntent` conforming type `DaysUntilReminderIntent` with a reminder parameter
     - Return a natural language response ("Your holiday is in 14 days")
     - Donate relevant intents after each app launch for Siri proactive suggestions
   - **Files to change**: New `DaysToGo/Intents/DaysUntilReminderIntent.swift`

5. **Search & Filter**
   - **Priority**: Low
   - **Rationale**: As the number of reminders grows (especially in History), finding a specific one becomes difficult. A search bar or colour-filter chip row would solve this.
   - **Proposed Scope**:
     - Add a `searchText: String` published property to `ReminderListViewModel`; filter `displayedReminders` by title when non-empty
     - Use SwiftUI's `.searchable` modifier on the `List` in `ReminderListView`
     - Optionally add colour filter chips below the segmented control
   - **Files to change**: `ReminderListViewModel.swift`, `ReminderListView.swift`

---

### Design & Aesthetics

6. **Widget "Days" Label** — ✅ Done in Phase 16 (December 2026)
   - **Priority**: High — quick win
   - **Rationale**: The widget shows a large number (e.g., `"5"`) with no unit. A user glancing at it cold cannot tell what it represents. A small `"days to go"` label beneath the count makes it self-explanatory.
   - **Proposed Scope**:
     - In `DaysToGoWidgetEntryView`, add a `Text("days to go")` label below the large number, styled in a smaller font. Omit the label when `daysRemaining == 0` (already shows `"Today"`).
   - **Files to change**: `DaysToGoWidget/DaysToGoWidget.swift`

7. **Featured "Next Up" Hero Card** — ✅ Done in Phase 16 (December 2026)
   - **Priority**: Medium
   - **Rationale**: The flat uniform tile list gives equal visual weight to a reminder 180 days away and one happening tomorrow. Promoting the nearest upcoming reminder to a larger hero card at the top of the list creates a clear visual hierarchy and immediately answers "what's coming up soonest?"
   - **Proposed Scope**:
     - Extract the first item of `futureReminders` as a hero card with larger title font, prominent day count, and a slightly different layout
     - Render remaining reminders in the existing tile style below
     - Only show the hero card when there is at least one future reminder
   - **Files to change**: `ReminderListView.swift`, possibly a new `HeroReminderCard.swift` component

8. **Edit & Delete Buttons in Toolbar (Detail View)** — ✅ Done in Phase 16 (December 2026)
   - **Priority**: Medium — quick win
   - **Rationale**: The Edit and Delete buttons sit at the bottom of a scrollable `ScrollView` in `ReminderDetailView`. On reminders with lots of data (photos, history, map) users must scroll all the way down to find them. Moving them to the navigation toolbar follows iOS conventions and makes them always reachable.
   - **Proposed Scope**:
     - Move the `Button("Edit")` to `.navigationBarTrailing` in the toolbar
     - Move the `Button("Delete")` to a destructive `Menu` or a `.navigationBarLeading` toolbar item with a confirmation dialog, replacing the current bottom-of-scroll placement
   - **Files to change**: `ReminderDetailView.swift`

9. **Personalised Greeting as Navigation Title**
   - **Priority**: Low
   - **Rationale**: The user's first name is stored in their profile but unused on the main list screen. A dynamic greeting like `"Good morning, Jon"` in the navigation bar adds warmth without cluttering the UI. The user profile already provides `greeting` and `firstName` properties.
   - **Proposed Scope**:
     - Set the `.navigationTitle` on `ReminderListView` to a time-of-day greeting using `profileStore.profile.firstName`
     - Fall back to `"Days To Go"` if the profile has no first name set
   - **Files to change**: `ReminderListView.swift`

10. **"Today" Celebration Animation**
    - **Priority**: Low
    - **Rationale**: When `daysRemaining == 0` the tile already shows `"Today"` in a yellow border, but the moment a user has been counting down to deserves more recognition. A brief pulse or confetti burst on the list view (triggered once per day) would make the app feel alive.
    - **Proposed Scope**:
        - Use a `matchedGeometryEffect` pulse or a `ConfettiView` (Swift package or custom particle system) triggered when the list first appears with at least one `daysRemaining == 0` reminder
        - Gate the animation so it only fires once per calendar day (store last-shown date in `UserDefaults`)
    - **Files to change**: `ReminderListView.swift`, possibly a new `ConfettiView.swift` component

11. **Countdown Progress Ring on Tiles**
    - **Priority**: Low
    - **Rationale**: A thin circular arc overlaid on a tile corner could show how far through the total countdown period the user is, giving instant visual context beyond the raw number. Requires knowing a "start date" for the reminder.
    - **Notes**: This feature depends on adding a `createdAt` or user-specified `startDate` to the `Reminder` model, which is a data model change. Worth revisiting once recurring reminders are implemented. (Multi-day reminders added `endDate`, but that is the end of the event, not the start of the countdown.)
    - **Files to change**: `DaysToGoKit/Reminder.swift`, `ReminderTile.swift`

### Maintenance

12. **Fix the Unit Test Target**
    - **Priority**: High
    - **Rationale**: `DaysToGoTests` doesn't compile (`ReminderDetailViewModelTests.swift`: "cannot find type 'Reminder' in scope"), so no unit tests run, including the new `LocationDayStoreTests`.
    - **Proposed Scope**: Add the missing `import DaysToGoKit` to the affected test files, update mocks for the current protocols, and run the suite on the iPhone Duo simulator. Note that `ReminderListViewModel.deleteReminder` now defers the store delete by 5 seconds (Undo); tests should call `commitPendingDeletion()` before asserting.
    - **Files to change**: `DaysToGoTests/**`

