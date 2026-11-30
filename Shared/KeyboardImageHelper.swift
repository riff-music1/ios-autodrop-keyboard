import Foundation
import ImageIO
import UIKit

public enum KeyboardImageHelper {
    public static let maxPixelDimension: CGFloat = 900.0
    public static let jpegQuality: CGFloat = 0.8

    private static var storageFileURL: URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = base.appendingPathComponent("AutoDrop", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("keyboard_bg.jpg", isDirectory: false)
    }

    public static func downsampleAndCompress(imageData: Data) -> Data? {
        let sourceOptions: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]
        guard let source = CGImageSourceCreateWithData(imageData as CFData, sourceOptions as CFDictionary) else {
            if let fallbackImage = UIImage(data: imageData) {
                return downsampleAndCompress(image: fallbackImage)
            }
            return nil
        }

        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: false,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixelDimension)
        ]
        guard let cgThumb = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
            if let fallbackImage = UIImage(data: imageData) {
                return downsampleAndCompress(image: fallbackImage)
            }
            return nil
        }

        let image = UIImage(cgImage: cgThumb, scale: 1.0, orientation: .up)
        return centerCropAndCompress(image: image)
    }

    public static func downsampleAndCompress(image: UIImage) -> Data? {
        let pixelWidth = image.size.width * image.scale
        let pixelHeight = image.size.height * image.scale
        guard pixelWidth > 0, pixelHeight > 0 else { return nil }

        let scaleFactor = min(1.0, maxPixelDimension / max(pixelWidth, pixelHeight))
        let targetSize = CGSize(
            width: max(1.0, (pixelWidth * scaleFactor).rounded()),
            height: max(1.0, (pixelHeight * scaleFactor).rounded())
        )

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return centerCropAndCompress(image: resized)
    }

    private static func centerCropAndCompress(image: UIImage) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }

        // Keep a balanced landscape/square aspect <= 900px so keyboard background fits portrait & landscape with minimal memory
        let targetWidth = min(maxPixelDimension, size.width)
        let maxRatioHeight = targetWidth * 0.85

        let finalSize: CGSize
        if size.height > maxRatioHeight && size.width >= size.height * 0.7 {
            finalSize = CGSize(width: targetWidth.rounded(), height: maxRatioHeight.rounded())
        } else {
            let downscale = min(1.0, maxPixelDimension / max(size.width, size.height))
            finalSize = CGSize(
                width: max(1.0, (size.width * downscale).rounded()),
                height: max(1.0, (size.height * downscale).rounded())
            )
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true

        let scale = max(finalSize.width / size.width, finalSize.height / size.height)
        let drawWidth = size.width * scale
        let drawHeight = size.height * scale
        let origin = CGPoint(
            x: (finalSize.width - drawWidth) * 0.5,
            y: (finalSize.height - drawHeight) * 0.5
        )

        let renderer = UIGraphicsImageRenderer(size: finalSize, format: format)
        let cropped = renderer.image { _ in
            image.draw(in: CGRect(origin: origin, size: CGSize(width: drawWidth, height: drawHeight)))
        }
        return cropped.jpegData(compressionQuality: jpegQuality)
    }

    @discardableResult
    public static func saveJPEGData(_ data: Data) -> Bool {
        guard let url = storageFileURL else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    public static func loadJPEGData() -> Data? {
        guard let url = storageFileURL, FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        return try? Data(contentsOf: url)
    }

    public static func loadBackgroundImage() -> UIImage? {
        guard let data = loadJPEGData(), !data.isEmpty else { return nil }
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixelDimension)
        ]
        if let cgThumb = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) {
            return UIImage(cgImage: cgThumb, scale: 1.0, orientation: .up)
        }
        return UIImage(data: data)
    }

    public static func deleteBackgroundImage() {
        guard let url = storageFileURL, FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

public extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    var isLightColor: Bool {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        let luminance = (0.299 * r) + (0.587 * g) + (0.114 * b)
        return luminance > 0.72
    }
}
