//
//  ReminderTile.swift
//  DaysToGo
//
//  Created by Jon Wright on 23/07/2025.
//
//  A reminder in the list. Tiles are sized by how soon the reminder is: the next
//  one is a large "Next up" tile, ones within a week are regular, and ones
//  further away are compact. In History a photo from the day fills the tile.
//

import SwiftUI
import DaysToGoKit

struct ReminderTile: View {
    enum Style {
        /// The next upcoming reminder.
        case hero
        /// Soon (within a week), in progress, or in History.
        case regular
        /// Further away.
        case compact
    }

    let reminder: Reminder
    var style: Style = .regular
    /// Show a "Today" / "Tomorrow" / "This week" badge.
    var showsStatus: Bool = true
    /// Use a photo from the reminder's day as the background (History).
    var showsPhoto: Bool = false

    @State private var photo: UIImage?

    private var tint: Color { colorFromString(reminder.backgroundColor) ?? Color(.systemGray5) }
    private var countdown: CountdownParts { CountdownParts(for: reminder) }
    private var hasPhoto: Bool { showsPhoto && photo != nil }
    /// Text is white over a photo and black over the pastel colours.
    private var ink: Color { hasPhoto ? .white : .black }

    private var cornerRadius: CGFloat { Self.cornerRadius(for: style) }

    static func cornerRadius(for style: Style) -> CGFloat {
        switch style {
        case .hero: return 26
        case .regular: return 20
        case .compact: return 16
        }
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(.white.opacity(hasPhoto ? 0.15 : 0.5), lineWidth: 1)
            )
            .shadow(color: (hasPhoto ? Color.black : tint).opacity(style == .hero ? 0.35 : 0.2),
                    radius: style == .hero ? 14 : 6, y: style == .hero ? 6 : 3)
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .task(id: showsPhoto ? reminder : nil) {
                guard showsPhoto else { return }
                let loaded = await TilePhotoLoader.shared.photo(for: reminder)
                withAnimation(.easeInOut(duration: 0.3)) { photo = loaded }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText)
            .accessibilityAddTraits(.isButton)
    }

    // MARK: Layout

    @ViewBuilder
    private var content: some View {
        switch style {
        case .hero:
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("NEXT UP")
                        .font(.caption.weight(.bold))
                        .tracking(2)
                        .foregroundColor(ink.opacity(0.6))
                    Spacer()
                    if showsStatus, let status { StatusBadge(status: status, ink: ink) }
                }
                HStack(alignment: .bottom, spacing: 12) {
                    titleBlock(titleFont: .title.weight(.bold), dateFont: .subheadline.weight(.medium))
                    Spacer(minLength: 8)
                    countBlock(numberSize: 64, unitFont: .subheadline.weight(.semibold))
                }
            }
            .padding(22)

        case .regular:
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    if showsStatus, let status { StatusBadge(status: status, ink: ink) }
                    titleBlock(titleFont: .title3.weight(.bold), dateFont: .subheadline)
                }
                Spacer(minLength: 8)
                countBlock(numberSize: 44, unitFont: .caption.weight(.semibold))
            }
            .padding(18)
            .frame(minHeight: showsPhoto ? 130 : nil, alignment: showsPhoto ? .bottom : .center)

        case .compact:
            HStack(alignment: .center, spacing: 12) {
                titleBlock(titleFont: .headline, dateFont: .footnote)
                Spacer(minLength: 8)
                countBlock(numberSize: 28, unitFont: .caption2.weight(.semibold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private func titleBlock(titleFont: Font, dateFont: Font) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(reminder.title)
                .font(titleFont)
                .foregroundColor(ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(dateText)
                .font(dateFont)
                .foregroundColor(ink.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func countBlock(numberSize: CGFloat, unitFont: Font) -> some View {
        let countdown = countdown
        return VStack(alignment: .trailing, spacing: 0) {
            if let number = countdown.number {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if let prefix = countdown.prefix {
                        Text(prefix)
                            .font(.system(size: numberSize * 0.4, weight: .bold, design: .rounded))
                    }
                    Text("\(number)")
                        .font(.system(size: numberSize, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(number)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Text(countdown.unit)
                    .font(unitFont)
                    .opacity(0.75)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: numberSize * 0.6, weight: .bold))
                Text(countdown.unit)
                    .font(.system(size: numberSize * 0.45, weight: .heavy, design: .rounded))
            }
        }
        .foregroundColor(ink)
        .fixedSize()
    }

    // MARK: Background

    @ViewBuilder
    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [tint, tint.opacity(0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            // A soft highlight so tiles don't look flat.
            RadialGradient(
                colors: [.white.opacity(0.45), .clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: style == .hero ? 320 : 220
            )
            if showsPhoto, let photo {
                Color.clear
                    .overlay(
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                    )
                    .clipped()
                    .transition(.opacity)
                // Darken towards the text so it stays readable.
                LinearGradient(
                    colors: [.black.opacity(0.05), .black.opacity(0.65)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                // Keep a hint of the reminder's colour.
                Rectangle()
                    .fill(tint)
                    .frame(width: 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: Text

    private var dateText: String {
        guard !reminder.isMultiDay else { return reminder.dateRangeText }
        let format: Date.FormatStyle = style == .compact
            ? .dateTime.weekday(.abbreviated).day().month(.abbreviated).year()
            : .dateTime.weekday(.wide).day().month(.wide).year()
        return reminder.date.formatted(format)
    }

    private var status: StatusBadge.Status? {
        if reminder.isInProgress { return .inProgress }
        guard !reminder.isPast else { return nil }
        switch reminder.daysRemaining {
        case 1: return .tomorrow
        case 2...7: return .thisWeek
        default: return nil
        }
    }

    private var accessibilityText: String {
        var parts = [reminder.title, reminder.dateRangeText, countdown.spoken]
        if let detail = countdown.detail { parts.append(detail) }
        if style == .hero { parts.insert("Next up", at: 0) }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Status badge

struct StatusBadge: View {
    enum Status {
        case tomorrow, thisWeek, inProgress

        var title: String {
            switch self {
            case .tomorrow: return "Tomorrow"
            case .thisWeek: return "This week"
            case .inProgress: return "Happening now"
            }
        }

        var icon: String {
            switch self {
            case .tomorrow: return "sunrise.fill"
            case .thisWeek: return "calendar"
            case .inProgress: return "airplane"
            }
        }
    }

    let status: Status
    var ink: Color = .black

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.icon)
            Text(status.title)
        }
            .font(.caption.weight(.semibold))
            .foregroundColor(ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(ink == .white ? Color.black.opacity(0.3) : Color.white.opacity(0.6), in: Capsule())
    }
}
