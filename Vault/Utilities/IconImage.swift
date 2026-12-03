import UIKit

/// Riduce un'immagine scelta dalle Foto a una piccola icona quadrata (PNG),
/// che poi viene salvata cifrata dentro la cassaforte.
@MainActor
enum IconImage {
    static func thumbnail(from image: UIImage, side: CGFloat = 128) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        let result = renderer.image { _ in
            let scale = max(side / image.size.width, side / image.size.height)
            let w = image.size.width * scale
            let h = image.size.height * scale
            image.draw(in: CGRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h))
        }
        return result.pngData()
    }
}
