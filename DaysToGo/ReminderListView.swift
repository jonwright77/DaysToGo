import SwiftUI
import DaysToGoKit

struct ReminderListView: View {
    @EnvironmentObject var calendarPrefs: CalendarPreferences
    @EnvironmentObject var displayPrefs: ReminderDisplayPreferences

    @StateObject private var viewModel: ReminderListViewModel
    private let reminderStore: ReminderStore

    @State private var showingAddReminder = false
    @State private var showingSettings = false
    @State private var didAnimate = false
    /// Whether the Today marker is on screen; when it isn't, a "Today" button appears.
    @State private var todayIsVisible = true
    /// The list opens on Today once; coming back from a reminder keeps your place.
    @State private var didScrollToToday = false

    /// Reminder shown on the second screen when the app spans both displays.
    @State private var selectedReminderID: Reminder.ID?
    /// Reminder pushed on the single-screen navigation stack.
    @State private var pushedReminder: Reminder?
    /// Inner screen only: hide the list so the reminder fills the screen,
    /// with Now and Then side by side.
    @AppStorage("detailFillsInnerScreen") private var detailFillsScreen = false

    init(reminderStore: ReminderStore) {
        self.reminderStore = reminderStore
        _viewModel = StateObject(wrappedValue: ReminderListViewModel(reminderStore: reminderStore))
    }

    var body: some View {
        DualScreenLayout(collapsesPrimary: detailFillsScreen) {
            // One screen: original push-navigation behaviour.
            NavigationStack {
                listScreen(isSplit: false)
                    .navigationDestination(item: $pushedReminder) { reminder in
                        ReminderDetailView(reminder: reminder, store: reminderStore)
                    }
            }
        } primary: {
            NavigationStack {
                listScreen(isSplit: true)
            }
        } secondary: {
            NavigationStack {
                detailScreen
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                withAnimation(.spring(duration: 0.4)) { detailFillsScreen.toggle() }
                            } label: {
                                Label(
                                    detailFillsScreen ? "Show List" : "Fill Screen",
                                    systemImage: detailFillsScreen ? "sidebar.leading" : "arrow.up.left.and.arrow.down.right"
                                )
                            }
                            .accessibilityHint(detailFillsScreen ? "Shows your reminders beside this one" : "Shows Now and Then side by side")
                        }
                    }
            }
        }
        .sheet(isPresented: $showingAddReminder) {
            AddReminderView { newReminder in
                viewModel.addReminder(newReminder)
                selectedReminderID = newReminder.id
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(calendarPrefs: calendarPrefs, displayPrefs: displayPrefs)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + AnimationTiming.listAnimationDelay) {
                didAnimate = true
            }
            // Trigger a refresh to update daysRemaining calculations
            viewModel.lastRefreshDate = Date()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            viewModel.commitPendingDeletion()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            // Update when app comes from background to refresh daysRemaining
            viewModel.lastRefreshDate = Date()
        }
    }

    // MARK: - Selection (dual-screen)

    /// The selected reminder if it is still in the list, otherwise the next upcoming one.
    private var selectedReminder: Reminder? {
        let reminders = viewModel.futureReminders + viewModel.pastReminders
        return reminders.first { $0.id == selectedReminderID } ?? viewModel.defaultReminder
    }

    // MARK: - Screens

    @ViewBuilder
    private func listScreen(isSplit: Bool) -> some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            if viewModel.hasReminders {
                timelineList(isSplit: isSplit)
            } else {
                emptyState
            }
        }
        .overlay(alignment: .bottom) {
            if let deleted = viewModel.pendingDeletion {
                undoToast(for: deleted)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.pendingDeletion?.id)
        .toolbar {
            // ⚙️ Settings Button (left)
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: {
                    showingSettings = true
                }) {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }

            // ➕ Add Reminder (right)
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    showingAddReminder = true
                }) {
                    Label("Add Reminder", systemImage: "plus")
                }
                .accessibilityLabel("Add new reminder")
            }
        }
    }

    private func undoToast(for reminder: Reminder) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "trash")
                .foregroundColor(.secondary)
            Text("Deleted “\(reminder.title)”")
                .lineLimit(1)
            Spacer(minLength: 8)
            Button("Undo") {
                viewModel.undoDelete()
            }
            .fontWeight(.semibold)
        }
        .font(.subheadline)
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Undo") { viewModel.undoDelete() }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 50))
                .foregroundColor(.gray)
            Text("No reminders yet")
                .font(.title3)
                .foregroundColor(.secondary)
            Text("Tap + to add one. Past reminders stay on the timeline above Today.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Timeline

    /// Past reminders above the Today marker, upcoming ones below. Opens on Today;
    /// scroll up for history.
    private func timelineList(isSplit: Bool) -> some View {
        ScrollViewReader { proxy in
            List {
                ForEach(viewModel.timeline) { entry in
                    timelineRow(for: entry, isSplit: isSplit)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .listRowSpacing(0)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollContentBackground(.hidden)
            .refreshable {
                await viewModel.refresh()
            }
            .onAppear {
                guard !didScrollToToday else { return }
                didScrollToToday = true
                DispatchQueue.main.async {
                    proxy.scrollTo(ReminderListViewModel.TimelineEntry.todayID, anchor: .top)
                }
            }
            .overlay(alignment: .bottom) {
                if !todayIsVisible && viewModel.pendingDeletion == nil {
                    Button {
                        withAnimation(.spring(duration: 0.5)) {
                            proxy.scrollTo(ReminderListViewModel.TimelineEntry.todayID, anchor: .top)
                        }
                    } label: {
                        Label("Today", systemImage: "smallcircle.filled.circle")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.regularMaterial, in: Capsule())
                            .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .accessibilityHint("Scrolls the timeline back to today")
                }
            }
            .animation(.spring(duration: 0.3), value: todayIsVisible)
        }
    }

    @ViewBuilder
    private func timelineRow(for entry: ReminderListViewModel.TimelineEntry, isSplit: Bool) -> some View {
        switch entry {
        case .month(let month):
            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.footnote.weight(.bold))
                .textCase(.uppercase)
                .tracking(1)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 18)
                .padding(.bottom, 4)
                .timelineRail(.line)
                .accessibilityAddTraits(.isHeader)

        case .today:
            todayMarker
                .id(ReminderListViewModel.TimelineEntry.todayID)
                .onAppear { todayIsVisible = true }
                .onDisappear { todayIsVisible = false }

        case .past(let reminder):
            reminderRow(for: reminder, isPast: true, isSplit: isSplit)

        case .upcoming(let reminder):
            reminderRow(for: reminder, isPast: false, isSplit: isSplit)
        }
    }

    private var todayMarker: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("TODAY")
                    .font(.footnote.weight(.heavy))
                    .tracking(1.5)
                    .foregroundColor(.accentColor)
                Text(Date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                    .font(.footnote.weight(.medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .fixedSize()
                Rectangle()
                    .fill(Color.accentColor.opacity(0.6))
                    .frame(height: 1.5)
            }
            if viewModel.futureReminders.isEmpty {
                Text("Nothing coming up. Tap + to add a reminder.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 12)
        .timelineRail(.today)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(viewModel.futureReminders.isEmpty
            ? "Today. Nothing coming up."
            : "Today. Upcoming reminders follow.")
    }

    /// The nearest upcoming reminder is large, ones within a week are regular,
    /// and ones further away are compact. Past tiles are all regular.
    private func tileStyle(for reminder: Reminder, isPast: Bool) -> ReminderTile.Style {
        guard !isPast else { return .regular }
        if reminder.id == viewModel.futureReminders.first?.id { return .hero }
        if reminder.isInProgress || reminder.daysRemaining <= 7 { return .regular }
        return .compact
    }

    private func reminderRow(for reminder: Reminder, isPast: Bool, isSplit: Bool) -> some View {
        let tint = colorFromString(reminder.backgroundColor) ?? Color(.systemGray4)
        return tileButton(for: reminder, isPast: isPast, isSplit: isSplit)
            .padding(.vertical, 6)
            .timelineRail(reminder.isMultiDay ? .span(tint, faded: isPast) : .dot(tint, faded: isPast))
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    viewModel.deleteReminder(reminder)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
    }

    @ViewBuilder
    private func tileButton(for reminder: Reminder, isPast: Bool, isSplit: Bool) -> some View {
        let style = tileStyle(for: reminder, isPast: isPast)
        let tile = ReminderTile(
            reminder: reminder,
            style: style,
            showsStatus: !isPast,
            showsPhoto: isPast
        )
            .scaleEffect(didAnimate ? 1.0 : 0.95)
            .opacity(didAnimate ? 1.0 : 0)
            .animation(.easeOut(duration: 0.4), value: didAnimate)

        if isSplit {
            // Both screens: tapping shows the reminder on the other screen.
            let isSelected = reminder.id == selectedReminder?.id
            Button {
                selectedReminderID = reminder.id
            } label: {
                tile
                    .overlay(
                        RoundedRectangle(cornerRadius: ReminderTile.cornerRadius(for: style), style: .continuous)
                            .stroke(Color.accentColor, lineWidth: isSelected ? 3 : 0)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            // A button rather than a NavigationLink, so the list shows no ">" beside each tile.
            Button {
                pushedReminder = reminder
            } label: {
                tile
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var detailScreen: some View {
        if let reminder = selectedReminder {
            ReminderDetailView(reminder: reminder, store: reminderStore)
                .id(reminder.id) // fresh view model per reminder
        } else {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                VStack(spacing: 12) {
                    Image(systemName: "rectangle.split.2x1")
                        .font(.system(size: 44))
                        .foregroundColor(.secondary)
                    Text("Select a reminder")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Timeline rail

/// The line down the left of the timeline, with a marker for each row: a dot for a
/// single day, a bar for a trip, and a larger dot for Today.
private struct TimelineRail: View {
    enum Marker {
        case line
        case today
        case dot(Color, faded: Bool)
        case span(Color, faded: Bool)
    }

    let marker: Marker
    static let width: CGFloat = 18
    static let gap: CGFloat = 10

    var body: some View {
        ZStack {
            // Runs a little past the row so neighbouring rows join up.
            Rectangle()
                .fill(Color(.systemGray4))
                .frame(width: 2)
                .frame(maxHeight: .infinity)
                .padding(.vertical, -6)

            switch marker {
            case .line:
                EmptyView()
            case .today:
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 14, height: 14)
                    .background(Circle().fill(Color.accentColor.opacity(0.25)).frame(width: 24, height: 24))
            case .dot(let tint, let faded):
                Circle()
                    .fill(tint)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.primary.opacity(0.35), lineWidth: 1))
                    .opacity(faded ? 0.7 : 1)
            case .span(let tint, let faded):
                Capsule()
                    .fill(tint)
                    .overlay(Capsule().stroke(Color.primary.opacity(0.35), lineWidth: 1))
                    .frame(width: 8)
                    .padding(.vertical, 18)
                    .opacity(faded ? 0.7 : 1)
            }
        }
        .frame(width: Self.width)
        .accessibilityHidden(true)
    }
}

private extension View {
    /// Leaves room on the left for the timeline rail and draws it behind the row.
    func timelineRail(_ marker: TimelineRail.Marker) -> some View {
        self
            .padding(.leading, TimelineRail.width + TimelineRail.gap)
            .background(alignment: .leading) {
                TimelineRail(marker: marker)
            }
    }
}
