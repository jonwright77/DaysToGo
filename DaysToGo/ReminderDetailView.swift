import SwiftUI
import Photos
import EventKit
import MapKit
import DaysToGoKit

struct ReminderDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var calendarPrefs: CalendarPreferences
    @EnvironmentObject var displayPrefs: ReminderDisplayPreferences

    @StateObject private var viewModel: ReminderDetailViewModel

    @State private var showingEdit = false
    @State private var selectedImage: UIImage?
    /// Which side the next day slides in from.
    @State private var flipEdge: Edge = .trailing

    init(reminder: Reminder, store: ReminderStore) {
        _viewModel = StateObject(wrappedValue: ReminderDetailViewModel(reminder: reminder, reminderStore: store))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // For past reminders (History), show the reminder date and what data is being displayed for
                // For future reminders, show reminder info at top, then reflective data section
                if viewModel.isBrowsingDays {
                    // MULTI-DAY VIEW - a trip that has started or finished: flip through its days
                    multiDayHeader
                } else if viewModel.reminder.daysRemaining < 0 {
                    // HISTORY VIEW - Past event - show the actual reminder date
                    Text(viewModel.reminder.title)
                        .font(.title)
                        .bold()

                    VStack(spacing: 8) {
                        Text(viewModel.reminder.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                            .font(.headline)
                        let daysAgo = abs(viewModel.reminder.daysRemaining)
                        Text("\(daysAgo) day\(daysAgo == 1 ? "" : "s") ago")
                            .font(.title2)
                            .fontWeight(.medium)
                        Text("Showing data from this day")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)

                    Divider()

                    if let description = viewModel.reminder.description, !description.isEmpty {
                        VStack(alignment: .leading) {
                            Text("Description")
                                .font(.headline)
                            Text(description)
                                .font(.body)
                        }
                        .padding(.horizontal)
                    }
                } else {
                    // REMINDERS VIEW - Future/today event - show reminder info, then reflective data
                    Text(viewModel.reminder.title)
                        .font(.title)
                        .bold()

                    Text(viewModel.reminder.dateRangeText)
                        .font(.headline)
                        .multilineTextAlignment(.center)

                    if viewModel.reminder.isMultiDay {
                        Text("\(viewModel.reminder.dayCount) days")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Text(viewModel.reminder.daysRemaining == 0 ? "Today" : "\(viewModel.reminder.daysRemaining) day\(viewModel.reminder.daysRemaining == 1 ? "" : "s") left")
                        .font(.title2)
                        .fontWeight(.medium)

                    if let description = viewModel.reminder.description, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Details")
                                .font(.headline)
                            Text(description)
                                .font(.body)
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)
                    }

                    Divider()
                        .padding(.top, 8)

                    // Reflective data section heading
                    if let reflectionDate = viewModel.reminder.reflectionDate {
                        Text("What happened on")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .padding(.top, 8)

                        Text(reflectionDate.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .padding(.bottom, 8)
                    }
                }

                daySections
                    .id(viewModel.dateForDataFetching)
                    .transition(.push(from: flipEdge))

                Spacer()

                HStack(spacing: 30) {
                    Button("Edit") {
                        showingEdit = true
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Edit reminder")

                    Button("Delete") {
                        viewModel.deleteReminder()
                        dismiss()
                    }
                    .foregroundColor(.red)
                    .accessibilityLabel("Delete reminder")
                }
            }
            .padding()
        }
        .simultaneousGesture(daySwipe)
        .navigationTitle("Reminder Details")
        .sheet(isPresented: Binding(
            get: { selectedImage != nil },
            set: { newValue in
                if !newValue {
                    selectedImage = nil
                }
            }
        )) {
            if let image = selectedImage {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .background(Color.black)
                        .onTapGesture {
                            selectedImage = nil
                        }
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            EditReminderView(reminder: $viewModel.reminder) { updated in
                viewModel.updateReminder(updated)
            }
        }
        .onAppear {
            viewModel.loadPhotosAndCalendarEvents(calendarPrefs: calendarPrefs)
        }
        .onChange(of: calendarPrefs.enabledCalendarIDs) {
            viewModel.loadPhotosAndCalendarEvents(calendarPrefs: calendarPrefs)
        }
        .onChange(of: viewModel.dateForDataFetching) {
            viewModel.loadPhotosAndCalendarEvents(calendarPrefs: calendarPrefs)
        }
        .onReceive(NotificationCenter.default.publisher(for: .deepSeekAPIKeyDidChange)) { _ in
            viewModel.loadNewsSummary()
        }
        .onReceive(UserProfileStore.shared.$profile.map(\.country).removeDuplicates().dropFirst()) { _ in
            // Country changed: show the summary for the new country (stored, or generated once).
            viewModel.loadNewsSummary()
        }
        .alert(isPresented: $viewModel.alertError.isPresent, error: viewModel.alertError) { error in
            Button("OK") {
                viewModel.alertError = nil
            }
            if error.shouldShowSettingsButton {
                Button("Open Settings") {
                    viewModel.alertError = nil
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        } message: { error in
            if let suggestion = error.recoverySuggestion {
                Text(suggestion)
            }
        }
    }

    // MARK: - Day data

    /// Photos, calendar, news and map for the day being shown.
    private var daySections: some View {
        VStack(spacing: 24) {
            // Photos Section
            if displayPrefs.showPhotos {
                Divider()

                if viewModel.isLoadingPhotos {
                    ProgressView()
                        .padding()
                } else if !viewModel.reflectionPhotos.isEmpty {
                    LazyVGrid(columns: [GridItem(), GridItem()], spacing: 8) {
                        ForEach(viewModel.reflectionPhotos, id: \.self) { image in
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 160, height: 160)
                                .clipped()
                                .cornerRadius(8)
                                .onTapGesture {
                                    selectedImage = image
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Reflection photo")
                        }
                    }
                    .padding(.top)
                } else if let fetchDate = viewModel.dateForDataFetching {
                    VStack {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("No Photos on \(fetchDate.formatted(date: .long, time: .omitted))")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }

                Divider()
            }

            // Calendar Events Section
            if displayPrefs.showCalendar {
                if viewModel.isLoadingEvents {
                    ProgressView()
                        .padding()
                } else if !viewModel.calendarEvents.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(viewModel.calendarEvents) { event in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.title)
                                    .font(.headline)
                                Text(event.time)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text(event.calendarName)
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            .padding(8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(event.title) at \(event.time) from \(event.calendarName) calendar")
                        }
                    }
                    .padding(.horizontal)
                } else if let fetchDate = viewModel.dateForDataFetching {
                    VStack {
                        Image(systemName: "calendar.badge.exclamationmark")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("No Calendar Events for \(fetchDate.formatted(date: .long, time: .omitted))")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }

                Divider()
            }

            // News on This Day Section (DeepSeek summary)
            if displayPrefs.showOnThisDay {
                NewsSummarySection(viewModel: viewModel)
                    .padding(.horizontal)

                Divider()
            }

            // Location Map Section
            if displayPrefs.showLocation {
                if viewModel.isLoadingLocations {
                    ProgressView()
                        .padding()
                } else if !viewModel.locationPoints.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("📍 Your Movements")
                            .font(.headline)
                            .padding(.horizontal)

                        LocationMapView(locationPoints: viewModel.locationPoints, date: viewModel.dateForDataFetching)
                            .padding(.horizontal)
                    }
                } else if let fetchDate = viewModel.dateForDataFetching {
                    VStack {
                        Image(systemName: "map")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("No Location Data for \(fetchDate.formatted(date: .long, time: .omitted))")
                            .foregroundColor(.secondary)
                        Text("Location tracking builds history over time")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                }
            }

        }
    }

    // MARK: - Multi-day

    private var multiDayHeader: some View {
        let reminder = viewModel.reminder
        return VStack(spacing: 16) {
            Text(reminder.title)
                .font(.title)
                .bold()
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                Text(reminder.dateRangeText)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                Text(multiDayStatus)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            DayFlipper(
                days: viewModel.browsableDays,
                totalDays: reminder.dayCount,
                selectedIndex: viewModel.selectedDayIndex,
                onSelect: { flip(to: $0) }
            )

            if let description = reminder.description, !description.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Details")
                        .font(.headline)
                    Text(description)
                        .font(.body)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
            }
        }
    }

    private var multiDayStatus: String {
        let reminder = viewModel.reminder
        if let day = reminder.currentDayNumber {
            return "Day \(day) of \(reminder.dayCount) · happening now"
        }
        let ago = abs(reminder.daysUntilEnd)
        return "\(reminder.dayCount) days · ended \(ago) day\(ago == 1 ? "" : "s") ago"
    }

    private func flip(to index: Int) {
        guard viewModel.isBrowsingDays, index != viewModel.selectedDayIndex else { return }
        flipEdge = index > viewModel.selectedDayIndex ? .trailing : .leading
        withAnimation(.easeInOut(duration: 0.3)) {
            viewModel.selectDay(index)
        }
    }

    /// Swipe left or right anywhere on the page to change day.
    private var daySwipe: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { value in
                guard viewModel.isBrowsingDays else { return }
                let dx = value.translation.width, dy = value.translation.height
                guard abs(dx) > 80, abs(dx) > abs(dy) * 2 else { return }
                flip(to: viewModel.selectedDayIndex + (dx < 0 ? 1 : -1))
            }
    }
}

// MARK: - Day flipper

/// "‹ Day 3 of 8 ›" with a strip of every day below it.
private struct DayFlipper: View {
    let days: [Date]
    let totalDays: Int
    let selectedIndex: Int
    let onSelect: (Int) -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    onSelect(selectedIndex - 1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .disabled(selectedIndex == 0)
                .accessibilityLabel("Previous day")

                Spacer()

                VStack(spacing: 2) {
                    Text("Day \(selectedIndex + 1) of \(totalDays)")
                        .font(.title3.weight(.semibold))
                    if days.indices.contains(selectedIndex) {
                        Text(days[selectedIndex].formatted(.dateTime.weekday(.wide).day().month(.wide)))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)

                Spacer()

                Button {
                    onSelect(selectedIndex + 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .disabled(selectedIndex >= days.count - 1)
                .accessibilityLabel("Next day")
            }

            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                            let isSelected = index == selectedIndex
                            Button {
                                onSelect(index)
                            } label: {
                                VStack(spacing: 2) {
                                    Text(day.formatted(.dateTime.weekday(.abbreviated)))
                                        .font(.caption2)
                                    Text(day.formatted(.dateTime.day()))
                                        .font(.headline)
                                }
                                .frame(width: 46, height: 52)
                                .foregroundColor(isSelected ? .white : .primary)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(isSelected ? Color.accentColor : Color(.secondarySystemBackground))
                                )
                            }
                            .buttonStyle(.plain)
                            .id(index)
                            .accessibilityLabel("Day \(index + 1), \(day.formatted(date: .complete, time: .omitted))")
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal)
                }
                .onAppear { reader.scrollTo(selectedIndex, anchor: .center) }
                .onChange(of: selectedIndex) { _, index in
                    withAnimation { reader.scrollTo(index, anchor: .center) }
                }
            }
        }
        .padding(.vertical, 8)
    }
}
