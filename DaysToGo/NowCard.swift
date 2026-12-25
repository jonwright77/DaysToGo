//
//  NowCard.swift
//  DaysToGo
//
//  The "Now" half of a reminder: a card in the reminder's colour with a large
//  countdown, and a timeline showing that the "Then" day is as far behind today
//  as the event is ahead.
//

import SwiftUI
import DaysToGoKit

// MARK: - Countdown wording

/// How a reminder's countdown reads, shared by the list tiles and the Now card.
struct CountdownParts: Equatable {
    /// "Day" before the number for a trip in progress.
    var prefix: String?
    /// The big number; nil for "Today".
    var number: Int?
    /// The words after the number ("days to go", "of 8"), or "Today".
    var unit: String
    /// An optional line underneath.
    var detail: String?

    init(for reminder: Reminder) {
        if let day = reminder.currentDayNumber {
            prefix = "Day"
            number = day
            unit = "of \(reminder.dayCount)"
            detail = "happening now"
        } else if reminder.isPast {
            let ago = reminder.isMultiDay ? abs(reminder.daysUntilEnd) : abs(reminder.daysRemaining)
            number = ago
            unit = ago == 1 ? "day ago" : "days ago"
            detail = reminder.isMultiDay ? "since your \(reminder.dayCount)-day trip ended" : nil
        } else if reminder.daysRemaining == 0 {
            number = nil
            unit = "Today"
            detail = reminder.isMultiDay ? "Day 1 of \(reminder.dayCount)" : nil
        } else {
            let days = reminder.daysRemaining
            number = days
            unit = days == 1 ? "day to go" : "days to go"
            detail = reminder.isMultiDay ? "\(reminder.dayCount)-day trip" : nil
        }
    }

    /// "64 days to go", "Day 3 of 8", "Today".
    var spoken: String {
        guard let number else { return unit }
        return [prefix, "\(number)", unit].compactMap { $0 }.joined(separator: " ")
    }
}

// MARK: - Now card

struct NowCard: View {
    let reminder: Reminder

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The number shown, counted up from zero when the card appears.
    @State private var shownCount = 0

    private var tint: Color { colorFromString(reminder.backgroundColor) ?? Color(.systemGray5) }

    var body: some View {
        let countdown = CountdownParts(for: reminder)
        VStack(spacing: 10) {
            Text("NOW")
                .font(.caption.weight(.bold))
                .tracking(2)
                .foregroundColor(.black.opacity(0.55))

            Text(reminder.title)
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundColor(.black)

            Text(reminder.dateRangeText)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundColor(.black.opacity(0.7))

            countdownView(countdown)
                .padding(.top, 2)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(
                    colors: [tint, tint.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.5), lineWidth: 1)
        )
        .shadow(color: tint.opacity(0.45), radius: 18, y: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(countdown))
        .onAppear { countUp(to: countdown.number) }
        .onChange(of: countdown.number) { _, newValue in countUp(to: newValue) }
    }

    @ViewBuilder
    private func countdownView(_ countdown: CountdownParts) -> some View {
        VStack(spacing: 4) {
            if countdown.number != nil {
                if let prefix = countdown.prefix {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(prefix)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                        bigNumber
                    }
                    Text(countdown.unit)
                        .font(.title3.weight(.semibold))
                } else {
                    bigNumber
                    Text(countdown.unit)
                        .font(.title3.weight(.semibold))
                }
            } else {
                Label(countdown.unit, systemImage: "sparkles")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .symbolEffect(.bounce, options: .nonRepeating, value: reminder.id)
            }
            if let detail = countdown.detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundColor(.black.opacity(0.65))
            }
        }
        .foregroundColor(.black)
    }

    private var bigNumber: some View {
        Text("\(shownCount)")
            .font(.system(size: 84, weight: .heavy, design: .rounded))
            .monospacedDigit()
            .contentTransition(.numericText(value: Double(shownCount)))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
    }

    private func countUp(to target: Int?) {
        guard let target else { return }
        if reduceMotion || target > 999 {
            shownCount = target
            return
        }
        shownCount = 0
        withAnimation(.snappy(duration: 0.9)) { shownCount = target }
    }

    private func accessibilityText(_ countdown: CountdownParts) -> String {
        [reminder.title, reminder.dateRangeText, countdown.spoken, countdown.detail].compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - Time mirror

/// Then ── N days ── Today ── N days ── Event, showing how the "Then" day is chosen.
struct TimeMirror: View {
    let thenDate: Date
    let eventDate: Date
    let days: Int
    let title: String

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack {
                    // The line, faded towards the past.
                    Capsule()
                        .fill(LinearGradient(
                            colors: [Color.secondary.opacity(0.25), Color.accentColor.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        .frame(height: 4)

                    HStack {
                        stop(icon: "clock.arrow.circlepath", filled: false)
                        Spacer()
                        stop(icon: "location.fill", filled: true)
                        Spacer()
                        stop(icon: "flag.fill", filled: true)
                    }

                    // "N days" labels over each half.
                    HStack(spacing: 0) {
                        gapLabel.frame(width: width / 2)
                        gapLabel.frame(width: width / 2)
                    }
                    .offset(y: -20)
                }
                .frame(height: proxy.size.height)
            }
            .frame(height: 60)

            HStack(alignment: .top) {
                caption("Then", thenDate.formatted(.dateTime.day().month(.abbreviated)), alignment: .leading)
                Spacer()
                caption("Today", Date().formatted(.dateTime.day().month(.abbreviated)), alignment: .center)
                Spacer()
                caption(title, eventDate.formatted(.dateTime.day().month(.abbreviated)), alignment: .trailing)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Today is \(days) day\(days == 1 ? "" : "s") after \(thenDate.formatted(date: .long, time: .omitted)) and \(days) day\(days == 1 ? "" : "s") before \(title).")
    }

    private var gapLabel: some View {
        Text("\(days) day\(days == 1 ? "" : "s")")
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundColor(.secondary)
    }

    private func stop(icon: String, filled: Bool) -> some View {
        Image(systemName: icon)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(filled ? .white : .accentColor)
            .frame(width: 32, height: 32)
            .background(Circle().fill(filled ? Color.accentColor : Color(.systemBackground)))
            .overlay(Circle().stroke(Color.accentColor, lineWidth: 2))
    }

    private func caption(_ title: String, _ date: String, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
            Text(date)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: 110, alignment: Alignment(horizontal: alignment, vertical: .top))
    }
}
