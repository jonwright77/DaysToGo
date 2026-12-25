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
    @State private var confirmingDelete = false
    /// Which side the next day slides in from.
    @State private var flipEdge: Edge = .trailing

    init(reminder: Reminder, store: ReminderStore) {
        _viewModel = StateObject(wrappedValue: ReminderDetailViewModel(reminder: reminder, reminderStore: store))
    }

    var body: some View {
        // Wide window (the whole unfolded Duo screen, or a window split by the hinge):
        // Now on the left, Then on the right. Otherwise Now sits above Then.
        DualScreenLayout {
            ScrollView {
                VStack(spacing: 28) {
                    nowPanel
                    thenPanel
                }
                .padding()
            }
            .simultaneousGesture(daySwipe)
        } primary: {
            ScrollView {
                nowPanel.padding()
            }
            .background(Color(.systemGroupedBackground))
        } secondary: {
            ScrollView {
                thenPanel.padding()
            }
            .simultaneousGesture(daySwipe)
        }
        .sensoryFeedback(.selection, trigger: viewModel.selectedDayIndex)
        .navigationTitle("") // the Now card shows the title
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Edit") { showingEdit = true }
                    .accessibilityLabel("Edit reminder")
                Button(role: .destructive) {
                    confirmingDelete = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                .accessibilityLabel("Delete reminder")
            }
        }
        .confirmationDialog(
            "Delete “\(viewModel.reminder.title)”?",
            isPresented: $confirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete Reminder", role: .destructive) {
                viewModel.deleteReminder()
                dismiss()
            }
        } message: {
            Text("This removes it from all your devices.")
        }
        .sheet(isPresented: Binding(
            get: { selectedImage != nil },
            set: { newValue in
                if !newValue {
                    selectedImage = nil
                }
            }
        )) {
            if let image = selectedImage {
                ZoomablePhotoView(
                    image: image,
                    title: viewModel.dateForDataFetching?.formatted(date: .abbreviated, time: .omitted) ?? "Photo"
                )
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

    // MARK: - Now

    /// The reminder itself: title, dates and the countdown.
    private var nowPanel: some View {
        let reminder = viewModel.reminder
        return VStack(spacing: 20) {
            NowCard(reminder: reminder)

            if reminder.daysRemaining > 0, let reflectionDate = reminder.reflectionDate {
                TimeMirror(
                    thenDate: reflectionDate,
                    eventDate: reminder.date,
                    days: reminder.daysRemaining,
                    title: reminder.title
                )
            }

            if let description = reminder.description, !description.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "Details", systemImage: "text.alignleft")
                    Text(description)
                        .font(.body)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Then

    /// The past day this reminder looks back at, with everything recorded on it.
    private var thenPanel: some View {
        VStack(alignment: .leading, spacing: 20) {
            thenHeader
            daySections
                .id(viewModel.dateForDataFetching)
                .transition(.push(from: flipEdge))
        }
    }

    private var thenHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("THEN")
                .font(.caption.weight(.bold))
                .tracking(2)
                .foregroundColor(.secondary)

            if viewModel.isBrowsingDays {
                DayFlipper(
                    days: viewModel.browsableDays,
                    totalDays: viewModel.reminder.dayCount,
                    selectedIndex: viewModel.selectedDayIndex,
                    onSelect: { flip(to: $0) }
                )
            } else if let date = viewModel.dateForDataFetching {
                Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(.title2.weight(.bold))
                Text(thenSubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var thenSubtitle: String {
        let reminder = viewModel.reminder
        if reminder.daysRemaining > 0 {
            let days = reminder.daysRemaining
            return "\(days) day\(days == 1 ? "" : "s") ago: as far back as \(reminder.title) is ahead"
        }
        if reminder.daysRemaining == 0 { return "Today so far" }
        return "The day itself"
    }

    // MARK: - Day data

    /// Photos, calendar, news and map for the day being shown. Sections with
    /// nothing to show are folded into one line at the end.
    private var daySections: some View {
        VStack(alignment: .leading, spacing: 28) {
            if displayPrefs.showPhotos && (viewModel.isLoadingPhotos || !viewModel.reflectionPhotos.isEmpty) {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Photos", systemImage: "photo.on.rectangle")
                    if viewModel.isLoadingPhotos {
                        loadingRow
                    } else {
                        photoGrid
                    }
                }
            }

            if displayPrefs.showCalendar && (viewModel.isLoadingEvents || !viewModel.calendarEvents.isEmpty) {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Calendar", systemImage: "calendar")
                    if viewModel.isLoadingEvents {
                        loadingRow
                    } else {
                        calendarList
                    }
                }
            }

            if displayPrefs.showOnThisDay {
                NewsSummarySection(viewModel: viewModel)
            }

            if displayPrefs.showLocation && (viewModel.isLoadingLocations || !viewModel.locationPoints.isEmpty) {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Your Movements", systemImage: "map")
                    if viewModel.isLoadingLocations {
                        loadingRow
                    } else {
                        LocationMapView(locationPoints: viewModel.locationPoints, date: viewModel.dateForDataFetching)
                    }
                }
            }

            if let summary = emptySectionsSummary {
                emptySummaryRow(summary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var loadingRow: some View {
        ProgressView()
            .frame(maxWidth: .infinity, minHeight: 80)
    }

    private var photoGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
            ForEach(viewModel.reflectionPhotos, id: \.self) { image in
                Button {
                    selectedImage = image
                } label: {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Photo from this day")
                .accessibilityHint("Opens the photo full screen")
            }
        }
    }

    private var calendarList: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(viewModel.calendarEvents) { event in
                HStack(alignment: .top, spacing: 12) {
                    Text(event.time)
                        .font(.subheadline.monospacedDigit())
                        .foregroundColor(.secondary)
                        .frame(minWidth: 64, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.title)
                            .font(.headline)
                        Text(event.calendarName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(event.title) at \(event.time) from \(event.calendarName) calendar")
            }
        }
    }

    /// Names of the enabled sections that finished loading with nothing to show.
    private var emptySectionsSummary: (names: [String], includesLocation: Bool)? {
        var names: [String] = []
        if displayPrefs.showPhotos && !viewModel.isLoadingPhotos && viewModel.reflectionPhotos.isEmpty {
            names.append("photos")
        }
        if displayPrefs.showCalendar && !viewModel.isLoadingEvents && viewModel.calendarEvents.isEmpty {
            names.append("calendar events")
        }
        let noLocation = displayPrefs.showLocation && !viewModel.isLoadingLocations && viewModel.locationPoints.isEmpty
        if noLocation { names.append("location history") }
        return names.isEmpty ? nil : (names, noLocation)
    }

    private func emptySummaryRow(_ summary: (names: [String], includesLocation: Bool)) -> some View {
        let list = ListFormatter.localizedString(byJoining: summary.names)
        let day = viewModel.dateForDataFetching?.formatted(date: .long, time: .omitted) ?? "this day"
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: "tray")
                .foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("No \(list) for \(day)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                if summary.includesLocation {
                    Text("Location history builds up over time while the app tracks your location.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemBackground).opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Multi-day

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

// MARK: - Section header

/// The heading used by each section of the reminder detail.
struct SectionHeader: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.title3.weight(.semibold))
            .labelStyle(SectionHeaderLabelStyle())
            .accessibilityAddTraits(.isHeader)
    }
}

private struct SectionHeaderLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon
                .foregroundColor(.accentColor)
            configuration.title
        }
    }
}
