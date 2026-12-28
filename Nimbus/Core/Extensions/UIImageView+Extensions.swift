//
//  UIImageView+Extensions.swift
//  Nimbus
//
//  Created by Canticle Technologies on 15/12/26.
//

import ObjectiveC
import UIKit

private final class ImageCacheManager {
    static let shared = ImageCacheManager()

    let cache = NSCache<NSURL, UIImage>()
    let session: URLSession

    private init() {
        cache.countLimit = 150
        let configuration = URLSessionConfiguration.default
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.timeoutIntervalForRequest = 15
        session = URLSession(configuration: configuration)
    }
}

private enum ImageLoadAssociatedKeys {
    static var currentURLKey: UInt8 = 0
    static var currentTaskKey: UInt8 = 0
}

public extension UIImageView {

    private var currentImageURL: URL? {
        get { objc_getAssociatedObject(self, &ImageLoadAssociatedKeys.currentURLKey) as? URL }
        set { objc_setAssociatedObject(self, &ImageLoadAssociatedKeys.currentURLKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var currentImageTask: URLSessionDataTask? {
        get { objc_getAssociatedObject(self, &ImageLoadAssociatedKeys.currentTaskKey) as? URLSessionDataTask }
        set { objc_setAssociatedObject(self, &ImageLoadAssociatedKeys.currentTaskKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    /// Loads an image asynchronously from a remote URL string with in-memory caching and cell-reuse protection.
    func setImage(from urlString: String?, placeholder: UIImage? = nil) {
        cancelImageLoad()
        image = placeholder

        guard let trimmed = urlString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              let url = URL(string: trimmed) else {
            return
        }

        if let cached = ImageCacheManager.shared.cache.object(forKey: url as NSURL) {
            image = cached
            return
        }

        currentImageURL = url
        let task = ImageCacheManager.shared.session.dataTask(with: url) { [weak self] data, response, error in
            guard error == nil,
                  let data = data,
                  let downloadedImage = UIImage(data: data) else {
                return
            }

            if let httpResponse = response as? HTTPURLResponse,
               !(200...299).contains(httpResponse.statusCode) {
                return
            }

            ImageCacheManager.shared.cache.setObject(downloadedImage, forKey: url as NSURL)

            DispatchQueue.main.async {
                guard let self = self, self.currentImageURL == url else { return }
                self.image = downloadedImage
            }
        }
        currentImageTask = task
        task.resume()
    }

    /// Cancels any active remote image download associated with this `UIImageView`.
    func cancelImageLoad() {
        currentImageTask?.cancel()
        currentImageTask = nil
        currentImageURL = nil
    }
}
