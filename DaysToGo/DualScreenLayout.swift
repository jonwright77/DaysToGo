//
//  DualScreenLayout.swift
//  DaysToGo
//
//  Spans content across both displays of a dual-screen / hinged iPhone.
//
//  On iOS 27.1+ the system reports where the hinge divides the window via
//  `GeometryProxy.reservedRegions(kind: .division)`. When an active division
//  region exists we lay out `primary` on one side of it and `secondary` on the
//  other, keeping all content out of the hinge (including its margins).
//  On every other device / OS version, or when only one screen is in use,
//  `single` is shown full-screen instead.
//

import SwiftUI

struct DualScreenLayout<Single: View, Primary: View, Secondary: View>: View {
    @ViewBuilder var single: () -> Single
    @ViewBuilder var primary: () -> Primary
    @ViewBuilder var secondary: () -> Secondary

    /// Bumped on hinge changes so the layout re-reads the reserved regions.
    @State private var hingeGeneration = 0

    var body: some View {
        if #available(iOS 27.1, *) {
            GeometryReader { proxy in
                let _ = hingeGeneration
                if let split = DualScreenSplit(proxy: proxy) {
                    splitBody(split)
                } else {
                    single()
                }
            }
            .ignoresSafeArea(.keyboard)
            .onHingeChange { _, _ in
                hingeGeneration &+= 1
            }
        } else {
            single()
        }
    }

    @available(iOS 27.1, *)
    @ViewBuilder
    private func splitBody(_ split: DualScreenSplit) -> some View {
        ZStack(alignment: .topLeading) {
            primary()
                .frame(width: split.primary.width, height: split.primary.height)
                .offset(x: split.primary.minX, y: split.primary.minY)
            secondary()
                .frame(width: split.secondary.width, height: split.secondary.height)
                .offset(x: split.secondary.minX, y: split.secondary.minY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The two pane rectangles on either side of the hinge, in the proxy's local space.
@available(iOS 27.1, *)
private struct DualScreenSplit {
    let primary: CGRect
    let secondary: CGRect

    /// Minimum usable size for a pane; anything smaller isn't worth splitting for.
    private static let minimumPaneLength: CGFloat = 200

    init?(proxy: GeometryProxy) {
        let bounds = CGRect(origin: .zero, size: proxy.size)
        guard let hinge = proxy
            .reservedRegions(kind: .division)
            .first(where: { $0.isActive })?
            .frame
            .intersection(bounds),
            !hinge.isNull
        else { return nil }

        // A hinge taller than it is wide splits left/right; otherwise top/bottom.
        if hinge.height >= hinge.width {
            primary = CGRect(x: 0, y: 0, width: hinge.minX, height: bounds.height)
            secondary = CGRect(x: hinge.maxX, y: 0, width: bounds.width - hinge.maxX, height: bounds.height)
            guard primary.width >= Self.minimumPaneLength,
                  secondary.width >= Self.minimumPaneLength else { return nil }
        } else {
            primary = CGRect(x: 0, y: 0, width: bounds.width, height: hinge.minY)
            secondary = CGRect(x: 0, y: hinge.maxY, width: bounds.width, height: bounds.height - hinge.maxY)
            guard primary.height >= Self.minimumPaneLength,
                  secondary.height >= Self.minimumPaneLength else { return nil }
        }
    }
}
