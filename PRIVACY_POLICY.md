# Privacy Policy for Days To Go

**Last Updated:** December 25, 2026

## Introduction

Days To Go ("we", "our", or "the app") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, and safeguard your information when you use our iOS application.

## Developer Information

**Developer:** Jon Wright
**Contact:** [Your email address]
**App Name:** Days To Go
**Platform:** iOS (iPhone and iPad)

## Information We Collect

### 1. Location Data

**What we collect:** Your device's precise geographic location coordinates, including latitude, longitude, timestamp, and accuracy measurements.

**How we collect it:** The app uses background location services to continuously track your location throughout the day.

**Why we collect it:** To build a location history so you can see where you were on reflection dates when viewing reminders. This helps provide context about your past activities.

**How long we keep it:** Location data is stored only on your device (it is not synced to iCloud) for 90 days. Data older than 90 days is automatically deleted.

**Maps:** When you open the full map of a day, the app shows your route on Apple Maps. To show the name of a place on the timeline and Look Around imagery, the app sends the coordinates of the point you select to Apple. Apple's privacy policy applies: https://www.apple.com/legal/privacy/

**Frequency:** The app records your location approximately every 20 meters of movement and always records your first location each day.

### 2. Photos

**What we collect:** Access to photos from your photo library based on the dates they were taken.

**How we collect it:** The app reads your photo library when you view a reminder to display photos from the corresponding reflection date.

**Why we collect it:** To show you photos from your past that correspond to the reflection dates of your reminders, helping you remember what you were doing.

**How we use it:** Photos are displayed within the app only. We do not upload, copy, or modify your photos. On the full map, the app reads the location stored in your photos (if any) to pin them on the map. This happens on your device only.

### 3. Calendar Events

**What we collect:** Read-only access to events from calendars you select within the app.

**How we collect it:** The app reads calendar events when you view a reminder to display events from the corresponding reflection date.

**Why we collect it:** To show you what calendar events you had on reflection dates, providing context about your past schedule.

**How we use it:** Calendar data is read-only and displayed within the app. We do not create, modify, or delete calendar events.

### 4. Reminder Data

**What we collect:**
- Reminder titles and dates
- Optional descriptions
- Selected background colors
- Creation and modification timestamps

**How we collect it:** You provide this information when creating or editing reminders.

**Why we collect it:** This is the core functionality of the app - to track your countdowns and reminders.

**How long we keep it:** Indefinitely, until you delete a reminder or uninstall the app.

### 5. User Profile Information

**What we collect:**
- First name (required during onboarding)
- Surname (optional)
- Country (selected during onboarding)

**How we collect it:** You provide this information during the onboarding process.

**Why we collect it:** To personalize your experience with greetings and profile display.

**How we use it:** Displayed in the Settings menu and used for personalized greetings throughout the app.

### 6. Display Preferences

**What we collect:** Your preferences for which data types to display (Photos, Calendar Events, News on This Day, Location), your map style, and your news digest settings (number of stories and the interests you type in).

**How we collect it:** You configure these settings in the Display Options menu.

**Why we collect it:** To customize which information appears in your reminder details based on your preferences.

## How We Store Your Data

### Local Storage

The following data is stored locally on your device:
- Location history (last 90 days)
- User profile information (name, country)
- User preferences and settings, including news digest settings and interests
- Display preferences
- Calendar preferences
- News summaries

### iCloud Storage (Private)

The following data is synced to your private iCloud account:
- Reminders (titles, dates and date ranges, descriptions, colors, notification and repeat settings)

**Important:** All data synced to iCloud is stored in your **private** iCloud account. We do not have access to your iCloud data. Your data is encrypted in transit and at rest using Apple's CloudKit encryption.

## Data Sharing

**We do not sell your data.** We do not share it with third parties, except for the limited information sent to the optional services described under Third-Party Services below (DeepSeek, if you add an API key; Google News, if you enter news interests; and Apple Maps).

- Location data: Stored only on your device
- Photos: Only read from your library, never copied or uploaded
- Calendar events: Only read from your device, never copied or uploaded
- Reminders: Stored only in your private iCloud account
- Profile information: Stored only on your device (your country is used to choose news headlines)

## Third-Party Services

### Apple CloudKit

We use Apple's CloudKit service to sync your reminders across your devices. CloudKit stores data in your private iCloud account. Apple's privacy policy applies to this service: https://www.apple.com/legal/privacy/

### News on This Day (GDELT, Wikipedia, Google News and DeepSeek)

The optional "News on This Day" feature shows a summary of the news on a reminder's reflection day:

- **GDELT Project and Wikipedia**: The app requests that day's news headlines from the GDELT Project's public API (filtered by the country in your profile) and Wikipedia's "Current events" page. These requests contain only the date and country code. No account or personal information is sent. Wikipedia's privacy policy: https://foundation.wikimedia.org/wiki/Privacy_policy
- **Google News**: If you have typed interests in Settings → DeepSeek → News Digest, the app turns them into short search terms (for example a team or topic name) and searches Google News for that day's stories, using the edition for your profile country. These requests contain the search terms, the date and the country code. No account or personal information is sent. Google's privacy policy: https://policies.google.com/privacy
- **DeepSeek**: If you add your own DeepSeek API key in Settings, the app sends DeepSeek the date, your profile country, the news headlines, the number of stories you chose and any interests you have typed in Settings → DeepSeek → News Digest, so it can write a summary. Only enter interests you are happy to share with DeepSeek. Your name, reminders, photos, calendar events and location are never sent. Requests are made with your API key and are subject to DeepSeek's privacy policy: https://platform.deepseek.com
- Your API key is stored in the device Keychain and is not synced to iCloud. Summaries are stored only on your device, and you can delete them in Settings → AI → DeepSeek.

**No analytics or tracking services:** We do not use Google Analytics, Facebook SDK, or any other third-party analytics or tracking services.

## Your Privacy Rights

### Access and Control

You have full control over your data:

- **View your data:** All your data is accessible within the app
- **Delete reminders:** Swipe to delete any reminder at any time
- **Delete location history:** Automatically deleted after 90 days, or uninstall the app
- **Disable features:** Toggle off Photos, Calendar, News on This Day, or Location in Display Options
- **Revoke permissions:** Disable location, photo, or calendar access in iOS Settings at any time
- **Delete all data:** Uninstalling the app deletes all local data. iCloud data can be removed by disabling iCloud for the app in iOS Settings

### Location Privacy

- **Background location is optional:** The app functions without location tracking
- **Always permission:** We request "Always" permission to build location history in the background
- **Disable anytime:** You can disable location access in iOS Settings → Days To Go → Location → Never
- **90-day limit:** Location data older than 90 days is automatically deleted
- **No sharing:** Your location is never shared with third parties or uploaded to our servers

### Photo and Calendar Privacy

- **Read-only access:** We only read your photos and calendar events, never modify or delete them
- **On-demand access:** Photos and calendar data are only accessed when you view a reminder
- **No uploads:** Photos and calendar events stay on your device and are never uploaded
- **Disable anytime:** Revoke access in iOS Settings → Days To Go → Photos/Calendars

## Data Security

We implement industry-standard security measures:

- **Encryption in transit:** All CloudKit sync uses HTTPS encryption
- **Encryption at rest:** iCloud data is encrypted using Apple's CloudKit encryption
- **Local storage:** Data is protected by your device's security (passcode, Face ID, Touch ID)
- **No server storage:** We do not operate our own servers or store your data outside your device and iCloud account

## Children's Privacy

Days To Go is not intended for children under 13. We do not knowingly collect personal information from children under 13. If you are a parent or guardian and believe your child has provided us with personal information, please contact us.

## Changes to This Privacy Policy

We may update this Privacy Policy from time to time. We will notify you of any changes by:
- Updating the "Last Updated" date at the top of this policy
- Displaying a notice within the app (for material changes)

Your continued use of the app after changes indicates acceptance of the updated Privacy Policy.

## Data Retention

- **Reminders:** Retained until you delete them or uninstall the app
- **Location history:** Automatically deleted after 90 days
- **User profile:** Retained until you uninstall the app
- **Preferences:** Retained until you uninstall the app
- **News summaries:** Retained on your device until you clear them in Settings → DeepSeek or uninstall the app

## Contact Us

If you have questions about this Privacy Policy or your data, please contact:

**Email:** [Your email address]
**Developer:** Jon Wright

## Your Consent

By using Days To Go, you consent to this Privacy Policy and agree to its terms.

---

## Summary

**What data we collect:**
- ✓ Location (background tracking, stored on device only, 90-day retention)
- ✓ Photos (read-only, not copied)
- ✓ Calendar events (read-only, not modified)
- ✓ Reminders (your created content)
- ✓ Profile (name, country)
- ✓ Preferences (display settings, news digest settings and interests)

**How we use it:**
- To display relevant photos, calendar events, news and location history on reflection dates and each day of a trip
- To sync your reminders across your devices via iCloud
- To personalize your experience

**Who we share it with:**
- No one, except: if you add a DeepSeek API key, the date, your country, news headlines and your news interests are sent to DeepSeek to write the news summary; search terms made from your news interests are sent to Google News with the date and your country; and coordinates you select on the full map are sent to Apple for place names and Look Around. Everything else stays on your device and your private iCloud account.

**Your rights:**
- Delete data anytime
- Disable features anytime
- Revoke permissions anytime
- Full control over your information
