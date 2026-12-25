//
//  ZoomablePhotoView.swift
//  DaysToGo
//
//  A full-screen photo with pinch and double-tap zoom, and drag to pan when zoomed.
//

import SwiftUI

struct ZoomablePhotoView: View {
    let image: UIImage
    var title: String = "Photo"

    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @State private var baseZoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(zoom)
                    .offset(offset)
                    .gesture(
                        MagnifyGesture()
                            .onChanged { zoom = max(1, min(5, baseZoom * $0.magnification)) }
                            .onEnded { _ in
                                baseZoom = zoom
                                if zoom == 1 { resetPan() }
                            }
                    )
                    .simultaneousGesture(
                        DragGesture()
                            .onChanged { value in
                                guard zoom > 1 else { return }
                                offset = CGSize(width: baseOffset.width + value.translation.width,
                                                height: baseOffset.height + value.translation.height)
                            }
                            .onEnded { _ in baseOffset = offset }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring(duration: 0.3)) {
                            if zoom > 1 {
                                zoom = 1
                                resetPan()
                            } else {
                                zoom = 2.5
                            }
                            baseZoom = zoom
                        }
                    }
                    .accessibilityLabel(title)
                    .accessibilityHint("Pinch or double-tap to zoom")
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func resetPan() {
        offset = .zero
        baseOffset = .zero
    }
}
