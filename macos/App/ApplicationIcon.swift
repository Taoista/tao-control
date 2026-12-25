import AppKit

enum ApplicationIcon {
    static func originalURL(for url: URL) -> URL {
        let target = url.resolvingSymlinksInPath()
        guard (try? target.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile) == true,
              let original = try? URL(resolvingAliasFileAt: target, options: [.withoutUI, .withoutMounting]) else {
            return target
        }
        return original.resolvingSymlinksInPath()
    }

    static func image(for url: URL) -> NSImage {
        NSWorkspace.shared.icon(forFile: originalURL(for: url).path)
    }
}
