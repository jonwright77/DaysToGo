# ``DaysToGoKit``

Models, protocols and constants shared by the Days To Go app and its widget.

## Overview

DaysToGoKit holds the code that both the app and the widget extension need: the
reminder model and its date logic, the location and news models, the service
protocols that the app's services implement (and that tests mock), and
app-wide constants such as the App Group identifier.

A ``Reminder`` counts down to its `date`. With an optional `endDate` it covers a
range of days, such as a holiday: it counts down to the first day, is "in
progress" until the last day, and then belongs in History, where each day can be
viewed in turn.

## Topics

### Reminders

- ``Reminder``

### Location and News

- ``LocationPoint``
- ``NewsSummary``

### User

- ``UserProfile``
- ``PastelColor``

### Services

- ``ReminderStoring``
- ``PhotoFetching``
- ``CalendarFetching``
- ``LocationFetching``
- ``NewsSummaryFetching``
