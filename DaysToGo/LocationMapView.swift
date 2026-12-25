//
//  LocationMapView.swift
//  DaysToGo
//
//  The map card on a reminder: a preview of the day's route. Tapping it opens
//  the full map (ExpandedMapView).
//

import SwiftUI
import MapKit
import DaysToGoKit

// MARK: - Route

/// The day's location points in time order, with distance and timings.
struct DayRoute {
    let points: [LocationPoint]

    init(_ points: [LocationPoint]) {
        self.points = points.sorted { $0.timestamp < $1.timestamp }
    }

    var start: LocationPoint? { points.first }
    var end: LocationPoint? { points.count > 1 ? points.last : nil }
    var coordinates: [CLLocationCoordinate2D] { points.map(\.coordinate) }

    /// Metres travelled between consecutive points.
    var distance: CLLocationDistance {
        zip(points, points.dropFirst()).reduce(0) { total, pair in
            total + CLLocation(latitude: pair.0.latitude, longitude: pair.0.longitude)
                .distance(from: CLLocation(latitude: pair.1.latitude, longitude: pair.1.longitude))
        }
    }

    var distanceText: String {
        Measurement(value: distance, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    var timeRangeText: String? {
        guard let first = points.first?.timestamp, let last = points.last?.timestamp else { return nil }
        let start = first.formatted(date: .omitted, time: .shortened)
        guard last.timeIntervalSince(first) >= 60 else { return start }
        return "\(start) – \(last.formatted(date: .omitted, time: .shortened))"
    }

    /// A region showing every coordinate given (route points by default) with some padding.
    func region(including extra: [CLLocationCoordinate2D] = []) -> MKCoordinateRegion? {
        let all = coordinates + extra
        guard let first = all.first else { return nil }
        let lats = all.map(\.latitude), lons = all.map(\.longitude)
        let minLat = lats.min() ?? first.latitude, maxLat = lats.max() ?? first.latitude
        let minLon = lons.min() ?? first.longitude, maxLon = lons.max() ?? first.longitude
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: max(0.01, (maxLat - minLat) * 1.4),
                longitudeDelta: max(0.01, (maxLon - minLon) * 1.4)
            )
        )
    }
}

// MARK: - Shared map content

/// Start and end pins.
struct RouteEndpointPin: View {
    enum Kind { case start, end }
    let kind: Kind

    var body: some View {
        Image(systemName: kind == .start ? "figure.walk.departure" : "flag.checkered")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(Circle().fill(kind == .start ? Color.green : Color.red))
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(radius: 2)
            .accessibilityLabel(kind == .start ? "Start" : "End")
    }
}

// MARK: - Preview card

/// The map card shown in the reminder detail. Tap to open the full map.
struct LocationMapView: View {
    let locationPoints: [LocationPoint]
    let date: Date?

    @State private var showingExpanded = false
    @Namespace private var transition

    private var route: DayRoute { DayRoute(locationPoints) }

    var body: some View {
        Button {
            showingExpanded = true
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                previewMap
                    .frame(height: 220)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 13, weight: .semibold))
                            .padding(8)
                            .background(.regularMaterial, in: Circle())
                            .padding(10)
                    }

                HStack(spacing: 14) {
                    Label(route.distanceText, systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    if let times = route.timeRangeText {
                        Label(times, systemImage: "clock")
                    }
                    Spacer()
                    Text("Open map")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentColor)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .modifier(ZoomSource(id: "map", namespace: transition))
        .accessibilityLabel("Map of your movements, \(route.distanceText). Opens the full map.")
        .fullScreenCover(isPresented: $showingExpanded) {
            ExpandedMapView(route: route, date: date)
                .modifier(ZoomDestination(id: "map", namespace: transition))
        }
    }

    private var previewMap: some View {
        let position: MapCameraPosition = route.region().map { .region($0) } ?? .automatic
        return Map(initialPosition: position, interactionModes: []) {
            if route.points.count > 1 {
                MapPolyline(coordinates: route.coordinates)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            if let start = route.start {
                Annotation("", coordinate: start.coordinate) { RouteEndpointPin(kind: .start) }
            }
            if let end = route.end {
                Annotation("", coordinate: end.coordinate) { RouteEndpointPin(kind: .end) }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Zoom transition (iOS 18+)

/// Makes the full map grow out of the card on iOS 18 and later.
private struct ZoomSource: ViewModifier {
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

private struct ZoomDestination: ViewModifier {
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}
