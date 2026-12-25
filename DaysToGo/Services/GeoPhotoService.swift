//
//  GeoPhotoService.swift
//  DaysToGo
//
//  Loads the photos taken on a day that have a location, for showing on the map.
//

import Photos
import UIKit
import CoreLocation

/// A photo from the library that has GPS coordinates.
struct GeoPhoto: Identifiable, Equatable {
    let id: String          // PHAsset.localIdentifier
    let coordinate: CLLocationCoordinate2D
    let date: Date?
    let thumbnail: UIImage

    static func == (lhs: GeoPhoto, rhs: GeoPhoto) -> Bool { lhs.id == rhs.id }
}

final class GeoPhotoService {
    static let shared = GeoPhotoService()

    private let imageManager = PHCachingImageManager()

    /// Photos taken on `date` that have a location, oldest first.
    /// Returns an empty array when Photos access hasn't been granted.
    func fetchGeotaggedPhotos(from date: Date, limit: Int = 80) async -> [GeoPhoto] {
        guard await isAuthorized() else { return [] }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }

        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "creationDate >= %@ AND creationDate < %@", start as NSDate, end as NSDate)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let result = PHAsset.fetchAssets(with: .image, options: options)

        var assets: [PHAsset] = []
        result.enumerateObjects { asset, _, stop in
            if asset.location != nil {
                assets.append(asset)
                if assets.count >= limit { stop.pointee = true }
            }
        }
        guard !assets.isEmpty else { return [] }

        let scale = await MainActor.run { UIScreen.main.scale }
        let size = CGSize(width: 160 * scale, height: 160 * scale)

        return await withTaskGroup(of: (Int, GeoPhoto?).self) { group in
            for (index, asset) in assets.enumerated() {
                group.addTask { [imageManager] in
                    guard let location = asset.location,
                          let image = await Self.requestImage(manager: imageManager, asset: asset, size: size, contentMode: .aspectFill) else {
                        return (index, nil)
                    }
                    return (index, GeoPhoto(
                        id: asset.localIdentifier,
                        coordinate: location.coordinate,
                        date: asset.creationDate,
                        thumbnail: image
                    ))
                }
            }
            var loaded: [(Int, GeoPhoto)] = []
            for await (index, photo) in group {
                if let photo { loaded.append((index, photo)) }
            }
            return loaded.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    /// A large version of the photo for full-screen viewing.
    func fullImage(for id: String, targetSize: CGSize) async -> UIImage? {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject else { return nil }
        return await Self.requestImage(manager: imageManager, asset: asset, size: targetSize, contentMode: .aspectFit)
    }

    private func isAuthorized() async -> Bool {
        var status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .notDetermined {
            status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }
        return status == .authorized || status == .limited
    }

    private static func requestImage(manager: PHImageManager, asset: PHAsset, size: CGSize, contentMode: PHImageContentMode) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat   // one callback only
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        return await withCheckedContinuation { continuation in
            manager.requestImage(for: asset, targetSize: size, contentMode: contentMode, options: options) { image, info in
                if let error = info?[PHImageErrorKey] as? Error {
                    AppLogger.photos.error("Error loading geotagged photo: \(error.localizedDescription)")
                }
                continuation.resume(returning: image)
            }
        }
    }
}
