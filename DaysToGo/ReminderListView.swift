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

    /// The selected reminder if it is still in the visible list, otherwise the first one.
    private var selectedReminder: Reminder? {
        let reminders = viewModel.displayedReminders
        return reminders.first { $0.id == selectedReminderID } ?? reminders.first
    }

    // MARK: - Screens

    @ViewBuilder
    private func listScreen(isSplit: Bool) -> some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // Segmented Control
                Picker("View Mode", selection: $viewModel.selectedView) {
                    Text("Reminders").tag(ReminderListViewModel.ReminderViewMode.reminders)
                    Text("History").tag(ReminderListViewModel.ReminderViewMode.history)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 12)

                if viewModel.displayedReminders.isEmpty {
                    emptyState
                } else {
                    reminderList(isSplit: isSplit)
                }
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
        VStack {
            Spacer()
            VStack(spacing: 16) {
                Image(systemName: viewModel.selectedView == .reminders ? "calendar.badge.exclamationmark" : "clock.arrow.circlepath")
                    .font(.system(size: 50))
                    .foregroundColor(.gray)
                Text(viewModel.selectedView == .reminders ? "No upcoming reminders" : "No past reminders")
                    .font(.title3)
                    .foregroundColor(.secondary)
                Text(viewModel.selectedView == .reminders ? "Tap + to add a reminder" : "Past reminders will appear here")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            Spacer()
        }
    }

    private func reminderList(isSplit: Bool) -> some View {
        List {
            ForEach(viewModel.displayedReminders) { reminder in
                row(for: reminder, isSplit: isSplit)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            viewModel.deleteReminder(reminder)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable {
            await viewModel.refresh()
        }
    }

    /// The nearest upcoming reminder is large, ones within a week are regular,
    /// and ones further away are compact. History tiles are all regular.
    private func tileStyle(for reminder: Reminder) -> ReminderTile.Style {
        guard viewModel.selectedView == .reminders else { return .regular }
        if reminder.id == viewModel.displayedReminders.first?.id { return .hero }
        if reminder.isInProgress || reminder.daysRemaining <= 7 { return .regular }
        return .compact
    }

    @ViewBuilder
    private func row(for reminder: Reminder, isSplit: Bool) -> some View {
        let style = tileStyle(for: reminder)
        let tile = ReminderTile(
            reminder: reminder,
            style: style,
            showsStatus: viewModel.selectedView == .reminders,
            showsPhoto: viewModel.selectedView == .history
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
