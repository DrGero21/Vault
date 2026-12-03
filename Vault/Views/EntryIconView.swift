import SwiftUI

/// L'icona di una voce: immagine scelta, emoji, oppure iniziale su sfondo colorato.
struct EntryIconView: View {
    let entry: Entry
    var size: CGFloat = 40

    var body: some View {
        Group {
            if let data = entry.iconImage, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let emoji = entry.iconEmoji, !emoji.isEmpty {
                Text(emoji)
                    .font(.system(size: size * 0.55))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.secondarySystemFill))
            } else {
                Text(entry.initial)
                    .font(.system(size: size * 0.45, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.color(for: entry.displayTitle))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * Theme.iconCornerRatio, style: .continuous))
        .accessibilityHidden(true)
    }
}
