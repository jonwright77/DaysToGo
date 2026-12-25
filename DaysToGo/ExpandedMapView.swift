//
//  ExpandedMapView.swift
//  DaysToGo
//
//  The full map of a day, opened from the map card on a reminder.
//
//  - Fully interactive map with map styles (standard, satellite, hybrid), compass,
//    scale and 3D pitch, and a button to fit the whole route.
//  - A timeline that scrubs or plays back through the day, showing where you were,
//    the time, the nearby place name and Look Around when Apple has imagery.
//  - On a wide window (the iPhone Duo's unfolded inner screen) the day's geotagged
//    photos appear on the map and in a gallery beside it. Selecting a photo flies the
//    map to it and moves the timeline to that time; scrubbing highlights the photo
//    taken nearest that time.
//

import SwiftUI
import MapKit
import DaysToGoKit

// MARK: - Map style

enum MapStyleChoice: String, CaseIterable, Identifiable {
    case standard, satellite, hybrid

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: return "Standard"
        case .satellite: return "Satellite"
        case .hybrid: return "Hybrid"
        }
    }

    var icon: String {
        switch self {
        case .standard: return "map"
        case .satellite: return "globe.europe.africa"
        case .hybrid: return "square.2.layers.3d"
        }
    }

    var mapStyle: MapStyle {
        switch self {
        case .standard: return .standard(elevation: .realistic, pointsOfInterest: .all)
        case .satellite: return .imagery(elevation: .realistic)
        case .hybrid: return .hybrid(elevation: .realistic, pointsOfInterest: .all)
        }
    }
}

// MARK: - Expanded map

struct ExpandedMapView: View {
    let route: DayRoute
    let date: Date?

    @Environment(\.dismiss) private var dismiss
    @AppStorage("expandedMapStyle") private var styleChoice: MapStyleChoice = .standard

    @State private var camera: MapCameraPosition = .automatic
    @State private var lastCamera: MapCamera?

    // Timeline
    @State private var scrubIndex: Int?
    @State private var isPlaying = false
    @State private var playTask: Task<Void, Never>?
    @State private var placeName: String?
    @State private var lookAroundScene: MKLookAroundScene?
    @State private var showingLookAround = false

    // Photos (wide layout only)
    @State private var photos: [GeoPhoto] = []
    @State private var isLoadingPhotos = true
    @State private var selectedPhotoID: GeoPhoto.ID?
    @State private var viewerPhoto: GeoPhoto?

    private let geocoder = CLGeocoder()

    var body: some View {
        DualScreenLayout {
            NavigationStack { mapScreen(showsPhotos: false) }
        } primary: {
            NavigationStack { photoGallery }
        } secondary: {
            NavigationStack { mapScreen(showsPhotos: true) }
        }
        .task {
            if let date {
                photos = await GeoPhotoService.shared.fetchGeotaggedPhotos(from: date)
            }
            isLoadingPhotos = false
        }
        .task(id: scrubIndex) { await describeScrubbedPoint() }
        .onDisappear { playTask?.cancel() }
        .sheet(item: $viewerPhoto) { photo in
            GeoPhotoViewer(photo: photo)
        }
    }

    private var scrubbedPoint: LocationPoint? {
        scrubIndex.flatMap { route.points.indices.contains($0) ? route.points[$0] : nil }
    }

    // MARK: Map screen

    private func mapScreen(showsPhotos: Bool) -> some View {
        Map(position: $camera) {
            routeContent
            if showsPhotos {
                ForEach(photos) { photo in
                    Annotation("", coordinate: photo.coordinate, anchor: .bottom) {
                        PhotoPin(photo: photo, isSelected: photo.id == selectedPhotoID)
                            .onTapGesture { select(photo, scrollMap: false) }
                    }
                }
            }
            if let point = scrubbedPoint {
                Annotation("", coordinate: point.coordinate) {
                    ScrubMarker()
                }
            }
        }
        .mapStyle(styleChoice.mapStyle)
        .mapControls {
            MapCompass()
            MapScaleView()
            MapPitchToggle()
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            lastCamera = context.camera
        }
        .safeAreaInset(edge: .bottom) {
            timelineCard
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
        }
        .navigationTitle(date?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()) ?? "Map")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    fitAll(includePhotos: showsPhotos)
                } label: {
                    Label("Show whole day", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                }
                Menu {
                    Picker("Map style", selection: $styleChoice) {
                        ForEach(MapStyleChoice.allCases) { choice in
                            Label(choice.title, systemImage: choice.icon).tag(choice)
                        }
                    }
                } label: {
                    Label("Map style", systemImage: styleChoice.icon)
                }
            }
        }
        .lookAroundViewer(isPresented: $showingLookAround, initialScene: lookAroundScene)
    }

    @MapContentBuilder
    private var routeContent: some MapContent {
        if route.points.count > 1 {
            MapPolyline(coordinates: route.coordinates)
                .stroke(
                    LinearGradient(colors: [.green, .accentColor, .red], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                )
        }
        ForEach(dotIndices, id: \.self) { index in
            let point = route.points[index]
            if index != 0 && index != route.points.count - 1 {
                Annotation("", coordinate: point.coordinate) {
                    Circle()
                        .fill(.white)
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(Color.accentColor, lineWidth: 2.5))
                        .padding(8) // bigger tap target
                        .contentShape(Circle())
                        .onTapGesture { scrub(to: index, follow: false) }
                }
            }
        }
        if let start = route.start {
            Annotation("", coordinate: start.coordinate) {
                RouteEndpointPin(kind: .start).onTapGesture { scrub(to: 0, follow: false) }
            }
        }
        if let end = route.end {
            Annotation("", coordinate: end.coordinate) {
                RouteEndpointPin(kind: .end).onTapGesture { scrub(to: route.points.count - 1, follow: false) }
            }
        }
    }

    /// Points that get a tappable dot. Drawing hundreds of annotations is slow and
    /// cluttered, so at most ~80 are shown; the timeline still covers every point.
    private var dotIndices: [Int] {
        LocationService.evenlySampled(Array(route.points.indices), maxCount: 80)
    }

    // MARK: Timeline

    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                if let point = scrubbedPoint {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(point.timestamp.formatted(date: .omitted, time: .shortened))
                            .font(.headline.monospacedDigit())
                        Text(placeName ?? " ")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(route.distanceText).font(.headline)
                        Text([route.timeRangeText, "\(route.points.count) locations"].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if lookAroundScene != nil {
                    Button {
                        showingLookAround = true
                    } label: {
                        Image(systemName: "binoculars.fill")
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())
                    .accessibilityLabel("Look Around")
                }
                if scrubIndex != nil {
                    Button {
                        stopPlaying()
                        withAnimation { scrubIndex = nil }
                    } label: {
                        Image(systemName: "xmark")
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())
                    .accessibilityLabel("Clear timeline position")
                }
            }

            if route.points.count > 1 {
                HStack(spacing: 12) {
                    Button(action: togglePlay) {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.borderedProminent)
                    .clipShape(Circle())
                    .accessibilityLabel(isPlaying ? "Pause" : "Play the day")

                    Slider(
                        value: Binding(
                            get: { Double(scrubIndex ?? 0) },
                            set: { scrub(to: Int($0.rounded()), follow: false) }
                        ),
                        in: 0...Double(route.points.count - 1),
                        step: 1,
                        onEditingChanged: { editing in
                            if !editing, let index = scrubIndex { scrub(to: index, follow: true) }
                        }
                    )
                    .accessibilityLabel("Time of day")
                    .accessibilityValue(scrubbedPoint?.timestamp.formatted(date: .omitted, time: .shortened) ?? "Start")
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .frame(maxWidth: 520)
    }

    private func scrub(to index: Int, follow: Bool) {
        guard route.points.indices.contains(index) else { return }
        if scrubIndex != index { scrubIndex = index }
        let point = route.points[index]
        if follow { fly(to: point.coordinate, animated: true) }
        highlightPhoto(near: point.timestamp)
    }

    private func togglePlay() {
        if isPlaying { stopPlaying(); return }
        let last = route.points.count - 1
        guard last > 0 else { return }
        if scrubIndex == nil || scrubIndex == last { scrub(to: 0, follow: true) }
        isPlaying = true
        playTask = Task {
            // Aim for a ~20 second playback whatever the number of points:
            // at most ~100 frames, skipping points on busy days.
            let frames = min(last, 100)
            let stride = max(1, Int((Double(last) / Double(frames)).rounded(.up)))
            let delay = max(0.15, min(0.8, 20.0 / Double(frames)))
            while !Task.isCancelled, let index = scrubIndex, index < last {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                guard !Task.isCancelled else { break }
                scrub(to: min(index + stride, last), follow: true)
            }
            isPlaying = false
        }
    }

    private func stopPlaying() {
        playTask?.cancel()
        playTask = nil
        isPlaying = false
    }

    /// Place name and Look Around for the scrubbed point, once the timeline settles.
    private func describeScrubbedPoint() async {
        placeName = nil
        lookAroundScene = nil
        guard let point = scrubbedPoint, !isPlaying else { return }
        try? await Task.sleep(nanoseconds: 400_000_000)
        guard !Task.isCancelled else { return }

        let location = CLLocation(latitude: point.latitude, longitude: point.longitude)
        if let placemark = try? await geocoder.reverseGeocodeLocation(location).first, !Task.isCancelled {
            placeName = [placemark.name, placemark.locality]
                .compactMap { $0 }
                .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
                .joined(separator: ", ")
        }
        guard !Task.isCancelled else { return }
        lookAroundScene = try? await MKLookAroundSceneRequest(coordinate: point.coordinate).scene
    }

    // MARK: Camera

    private func fly(to coordinate: CLLocationCoordinate2D, animated: Bool, distance: Double? = nil) {
        let current = lastCamera
        let target = MapCamera(
            centerCoordinate: coordinate,
            distance: distance ?? min(current?.distance ?? 3000, 20_000),
            heading: current?.heading ?? 0,
            pitch: current?.pitch ?? 0
        )
        if animated {
            withAnimation(.easeInOut(duration: 0.5)) { camera = .camera(target) }
        } else {
            camera = .camera(target)
        }
    }

    private func fitAll(includePhotos: Bool) {
        let extra = includePhotos ? photos.map(\.coordinate) : []
        withAnimation(.easeInOut(duration: 0.6)) {
            camera = route.region(including: extra).map { .region($0) } ?? .automatic
        }
    }

    // MARK: Photos

    private func select(_ photo: GeoPhoto, scrollMap: Bool) {
        stopPlaying()
        selectedPhotoID = photo.id
        if scrollMap { fly(to: photo.coordinate, animated: true, distance: min(lastCamera?.distance ?? 1500, 1500)) }
        // Move the timeline to the moment the photo was taken.
        if let taken = photo.date, let index = nearestPointIndex(to: taken) {
            scrubIndex = index
        }
    }

    private func highlightPhoto(near time: Date) {
        guard !photos.isEmpty else { return }
        let nearest = photos
            .compactMap { photo in photo.date.map { (photo, abs($0.timeIntervalSince(time))) } }
            .min { $0.1 < $1.1 }
        if let nearest, nearest.1 <= 30 * 60, selectedPhotoID != nearest.0.id {
            selectedPhotoID = nearest.0.id
        }
    }

    private func nearestPointIndex(to time: Date) -> Int? {
        route.points.indices.min {
            abs(route.points[$0].timestamp.timeIntervalSince(time)) < abs(route.points[$1].timestamp.timeIntervalSince(time))
        }
    }

    private var photoGallery: some View {
        Group {
            if isLoadingPhotos {
                ProgressView("Finding photos…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if photos.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "mappin.slash")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No photos with a location")
                        .font(.headline)
                    Text("Photos taken on this day that include a location will appear here and on the map.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { reader in
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                            ForEach(photos) { photo in
                                GalleryCell(photo: photo, isSelected: photo.id == selectedPhotoID)
                                    .id(photo.id)
                                    .onTapGesture {
                                        if selectedPhotoID == photo.id {
                                            viewerPhoto = photo
                                        } else {
                                            select(photo, scrollMap: true)
                                        }
                                    }
                                    .contextMenu {
                                        Button {
                                            viewerPhoto = photo
                                        } label: {
                                            Label("View Photo", systemImage: "arrow.up.left.and.arrow.down.right")
                                        }
                                        Button {
                                            select(photo, scrollMap: true)
                                        } label: {
                                            Label("Show on Map", systemImage: "map")
                                        }
                                    }
                            }
                        }
                        .padding(12)
                        Text("Tap a photo to find it on the map, tap again to view it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                            .padding(.bottom, 16)
                    }
                    .onChange(of: selectedPhotoID) { _, id in
                        guard let id else { return }
                        withAnimation { reader.scrollTo(id, anchor: .center) }
                    }
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(photos.isEmpty ? "Photos" : "\(photos.count) Photo\(photos.count == 1 ? "" : "s")")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Pieces

private struct ScrubMarker: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.accentColor.opacity(0.25))
                .frame(width: 44, height: 44)
                .scaleEffect(pulse ? 1 : 0.5)
                .opacity(pulse ? 0 : 1)
            Circle()
                .fill(Color.accentColor)
                .frame(width: 18, height: 18)
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(radius: 3)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { pulse = true }
        }
        .allowsHitTesting(false)
    }
}

private struct PhotoPin: View {
    let photo: GeoPhoto
    let isSelected: Bool

    var body: some View {
        let size: CGFloat = isSelected ? 68 : 44
        VStack(spacing: 0) {
            Image(uiImage: photo.thumbnail)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? Color.accentColor : .white, lineWidth: 3)
                )
            Image(systemName: "triangle.fill")
                .font(.system(size: 10))
                .foregroundStyle(isSelected ? Color.accentColor : .white)
                .rotationEffect(.degrees(180))
                .offset(y: -3)
        }
        .shadow(radius: 3)
        .animation(.spring(duration: 0.3), value: isSelected)
        .zIndex(isSelected ? 1 : 0)
        .accessibilityLabel("Photo taken \(photo.date?.formatted(date: .omitted, time: .shortened) ?? "")")
    }
}

private struct GalleryCell: View {
    let photo: GeoPhoto
    let isSelected: Bool

    var body: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                Image(uiImage: photo.thumbnail)
                    .resizable()
                    .scaledToFill()
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(alignment: .bottomLeading) {
                if let date = photo.date {
                    Text(date.formatted(date: .omitted, time: .shortened))
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(6)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.accentColor, lineWidth: isSelected ? 4 : 0)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Photo taken \(photo.date?.formatted(date: .omitted, time: .shortened) ?? "")")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Full-screen photo with pinch to zoom.
private struct GeoPhotoViewer: View {
    let photo: GeoPhoto

    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var zoom: CGFloat = 1
    @State private var baseZoom: CGFloat = 1

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                Image(uiImage: image ?? photo.thumbnail)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(zoom)
                    .gesture(
                        MagnifyGesture()
                            .onChanged { zoom = max(1, min(5, baseZoom * $0.magnification)) }
                            .onEnded { _ in baseZoom = zoom }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation {
                            zoom = zoom > 1 ? 1 : 2.5
                            baseZoom = zoom
                        }
                    }
            }
            .navigationTitle(photo.date?.formatted(date: .abbreviated, time: .shortened) ?? "Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .task {
            let scale = UIScreen.main.scale
            let bounds = UIScreen.main.bounds.size
            image = await GeoPhotoService.shared.fullImage(
                for: photo.id,
                targetSize: CGSize(width: bounds.width * scale * 2, height: bounds.height * scale * 2)
            )
        }
    }
}
