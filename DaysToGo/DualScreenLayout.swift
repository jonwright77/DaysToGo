//
//  DualScreenLayout.swift
//  DaysToGo
//
//  Shows a list/detail split when there's room for it, and a single view otherwise.
//
//  - Large inner screen (iPhone Duo open, or any window at least `minimumSplitWidth`
//    wide): `primary` on the left, `secondary` on the right, separated by a divider.
//  - Window divided by a hinge (iOS 27.1+ `.division` reserved region): the panes are
//    placed either side of the hinge so no content sits in the gap.
//  - Front/cover screen, narrow multitasking windows and regular iPhones: `single`.
//

import SwiftUI

struct DualScreenLayout<Single: View, Primary: View, Secondary: View>: View {
    /// When split, hide `primary` and give `secondary` the whole width. The views
    /// keep their identity, so state such as a detail's view model survives.
    var collapsesPrimary: Bool = false
    @ViewBuilder var single: () -> Single
    @ViewBuilder var primary: () -> Primary
    @ViewBuilder var secondary: () -> Secondary

    /// Windows at least this wide get the split. The Duo's front screen is ~466pt
    /// wide and its inner screen ~670pt, so only the inner screen qualifies.
    static var minimumSplitWidth: CGFloat { 600 }

    /// Bumped on hinge changes so the layout re-reads the reserved regions.
    @State private var hingeGeneration = 0

    var body: some View {
        GeometryReader { proxy in
            let _ = hingeGeneration
            if let split = SplitGeometry.make(proxy: proxy, minimumSplitWidth: Self.minimumSplitWidth) {
                splitBody(split)
            } else {
                single()
            }
        }
        .ignoresSafeArea(.keyboard)
        .modifier(HingeChangeObserver { hingeGeneration &+= 1 })
    }

    private func splitBody(_ split: SplitGeometry) -> some View {
        let secondaryFrame = collapsesPrimary ? split.bounds : split.secondary
        return ZStack(alignment: .topLeading) {
            primary()
                .frame(width: split.primary.width, height: split.primary.height)
                .offset(x: collapsesPrimary ? -split.primary.width : split.primary.minX, y: split.primary.minY)
                .opacity(collapsesPrimary ? 0 : 1)
                .accessibilityHidden(collapsesPrimary)
                .allowsHitTesting(!collapsesPrimary)
            if let divider = split.divider, !collapsesPrimary {
                Rectangle()
                    .fill(Color(.separator))
                    .frame(width: divider.width, height: divider.height)
                    .offset(x: divider.minX, y: divider.minY)
                    .ignoresSafeArea()
            }
            secondary()
                .frame(width: secondaryFrame.width, height: secondaryFrame.height)
                .offset(x: secondaryFrame.minX, y: secondaryFrame.minY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Re-evaluates layout when the hinge changes (iOS 27.1+; no-op earlier).
private struct HingeChangeObserver: ViewModifier {
    let onChange: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.onHingeChange { _, _ in onChange() }
        } else {
            content
        }
    }
}

/// Pane rectangles in the proxy's local space.
private struct SplitGeometry {
    let primary: CGRect
    let secondary: CGRect
    /// A visible divider line for side-by-side splits (nil when split by a physical hinge).
    let divider: CGRect?
    /// The whole area, used when the primary pane is collapsed.
    var bounds: CGRect {
        primary.union(secondary).union(divider ?? .null)
    }

    /// Minimum usable size for a pane when splitting around a hinge.
    private static let minimumPaneLength: CGFloat = 200

    static func make(proxy: GeometryProxy, minimumSplitWidth: CGFloat) -> SplitGeometry? {
        let bounds = CGRect(origin: .zero, size: proxy.size)

        if #available(iOS 27.1, *), let hinge = hingeRect(in: proxy, bounds: bounds) {
            return splitting(around: hinge, in: bounds)
        }

        // Large single display (e.g. the inner screen): list on the left, detail on the right.
        guard bounds.width >= minimumSplitWidth else { return nil }
        let listWidth = (min(max(bounds.width * 0.4, 300), 420)).rounded()
        let line: CGFloat = 1 / UIScreen.main.scale
        return SplitGeometry(
            primary: CGRect(x: 0, y: 0, width: listWidth, height: bounds.height),
            secondary: CGRect(x: listWidth + line, y: 0, width: bounds.width - listWidth - line, height: bounds.height),
            divider: CGRect(x: listWidth, y: 0, width: line, height: bounds.height)
        )
    }

    @available(iOS 27.1, *)
    private static func hingeRect(in proxy: GeometryProxy, bounds: CGRect) -> CGRect? {
        guard let frame = proxy.reservedRegions(kind: .division).first(where: { $0.isActive })?.frame else {
            return nil
        }
        let hinge = frame.intersection(bounds)
        return hinge.isNull ? nil : hinge
    }

    private static func splitting(around hinge: CGRect, in bounds: CGRect) -> SplitGeometry? {
        let primary: CGRect
        let secondary: CGRect
        // A hinge taller than it is wide splits left/right; otherwise top/bottom.
        if hinge.height >= hinge.width {
            primary = CGRect(x: 0, y: 0, width: hinge.minX, height: bounds.height)
            secondary = CGRect(x: hinge.maxX, y: 0, width: bounds.width - hinge.maxX, height: bounds.height)
            guard primary.width >= minimumPaneLength, secondary.width >= minimumPaneLength else { return nil }
        } else {
            primary = CGRect(x: 0, y: 0, width: bounds.width, height: hinge.minY)
            secondary = CGRect(x: 0, y: hinge.maxY, width: bounds.width, height: bounds.height - hinge.maxY)
            guard primary.height >= minimumPaneLength, secondary.height >= minimumPaneLength else { return nil }
        }
        return SplitGeometry(primary: primary, secondary: secondary, divider: nil)
    }
}
