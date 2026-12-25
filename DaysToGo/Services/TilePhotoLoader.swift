//
//  TilePhotoLoader.swift
//  DaysToGo
//
//  Picks one photo from a past reminder's day(s) to use as its tile background
//  in History. Never asks for Photos permission: if access hasn't been granted
//  yet, tiles simply keep their colour.
//

import Photos
import UIKit
import DaysToGoKit

@MainActor
final class TilePhotoLoader {
    static let shared = TilePhotoLoader()

    /// Keyed by reminder id and dates, so editing the dates picks a new photo.
    private var cache: [String: UIImage] = [:]
    private var misses: Set<String> = []
    private let manager = PHCachingImageManager()

    /// A photo from the reminder's day(s): a favourite if there is one, otherwise
    /// one from the middle of the day. Nil when there are no photos or no access.
    func photo(for reminder: Reminder) async -> UIImage? {
        let key = "\(reminder.id)|\(reminder.startDay.timeIntervalSince1970)|\(reminder.endDay.timeIntervalSince1970)"
        if let cached = cache[key] { return cached }
        if misses.contains(key) { return nil }

        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .authorized || status == .limited else { return nil }

        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: reminder.endDay) else { return nil }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "creationDate >= %@ AND creationDate < %@", reminder.startDay as NSDate, end as NSDate)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let result = PHAsset.fetchAssets(with: .image, options: options)
        guard result.count > 0 else {
            misses.insert(key)
            return nil
        }

        var favourite: PHAsset?
        result.enumerateObjects { asset, _, stop in
            if asset.isFavorite {
                favourite = asset
                stop.pointee = true
            }
        }
        let asset = favourite ?? result.object(at: result.count / 2)

        let requestOptions = PHImageRequestOptions()
        requestOptions.deliveryMode = .highQualityFormat // one callback
        requestOptions.resizeMode = .fast
        requestOptions.isNetworkAccessAllowed = true
        let size = CGSize(width: 900, height: 600)

        let image: UIImage? = await withCheckedContinuation { continuation in
            manager.requestImage(for: asset, targetSize: size, contentMode: .aspectFill, options: requestOptions) { image, _ in
                continuation.resume(returning: image)
            }
        }
        if let image {
            cache[key] = image
        } else {
            misses.insert(key)
        }
        return image
    }
}
