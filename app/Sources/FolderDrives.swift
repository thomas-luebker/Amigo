// Folders as Amiga hard drives (GitHub #4).
//
// WinUAE mounts a host directory itself (`filesystem2=`, fsdb_unix); what
// iOS adds is permission. A folder inside Amigo's own Documents needs
// none. A folder picked from elsewhere in Files (iCloud Drive, On My
// iPhone, a file provider) is readable only while its security scope is
// open, and only for this launch, so a bookmark is kept per folder and
// reopened at every start, before WinUAE reads the config. If the
// bookmark resolves to a new path (the folder moved, or the provider
// changed its location), the config lines are rewritten to match.

import UIKit
import UniformTypeIdentifiers

enum FolderDrives {
    private static let key = "folderDriveBookmarks"

    /// path (as written in the config) → bookmark data
    private static var bookmarks: [String: Data] {
        get { UserDefaults.standard.dictionary(forKey: key) as? [String: Data] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    /// URLs whose scope is open. Kept for the whole run: WinUAE reads the
    /// folder at any time, and a restart reuses the same paths.
    private static var open: [String: URL] = [:]

    static func isInsideAmigo(_ url: URL) -> Bool {
        ConfigStore.canonicalPath(url.standardizedFileURL.path)
            .hasPrefix(ConfigStore.canonicalPath(ConfigStore.winuaeDir.standardizedFileURL.path) + "/")
    }

    /// Called with the URL the folder picker returned. Opens its scope,
    /// remembers it, and mounts it.
    static func mountPicked(_ url: URL) {
        let path = ConfigStore.canonicalPath(url.path)
        if !isInsideAmigo(url) {
            guard url.startAccessingSecurityScopedResource() else {
                NSLog("iPadUAE folder: no access to %@", url.path)
                return
            }
            open[path] = url
            if let data = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                var b = bookmarks
                b[path] = data
                bookmarks = b
            }
        }
        ConfigStore.mountFolder(url: url)
    }

    /// At launch: reopen every remembered folder that is still mounted in
    /// some config, and forget the rest.
    static func restoreAccess() {
        var b = bookmarks
        guard !b.isEmpty else { return }
        let configs = [ConfigStore.configURL]
            + ConfigStore.files(in: ConfigStore.configurationsDir, extensions: ["uae"])
        let texts = configs.compactMap { try? String(contentsOf: $0, encoding: .utf8) }
        for (path, data) in b {
            guard texts.contains(where: { $0.contains(":" + path + ",") }) else {
                b[path] = nil
                continue
            }
            var stale = false
            guard let url = try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil,
                                     bookmarkDataIsStale: &stale) else {
                NSLog("iPadUAE folder: bookmark for %@ no longer resolves", path)
                continue
            }
            guard url.startAccessingSecurityScopedResource() else {
                NSLog("iPadUAE folder: access to %@ refused", path)
                continue
            }
            let now = ConfigStore.canonicalPath(url.path)
            open[now] = url
            if now != path {
                for c in configs { rewrite(c, from: path, to: now) }
                b[path] = nil
                stale = true
            }
            if stale, let fresh = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                b[now] = fresh
            }
        }
        bookmarks = b
    }

    private static func rewrite(_ file: URL, from old: String, to new: String) {
        guard var text = try? String(contentsOf: file, encoding: .utf8),
              text.contains(":" + old + ",") else { return }
        text = text.replacingOccurrences(of: ":" + old + ",", with: ":" + new + ",")
        try? text.write(to: file, atomically: true, encoding: .utf8)
        NSLog("iPadUAE folder: moved %@ -> %@ in %@", old, new, file.lastPathComponent)
    }
}

/// The folder picker, presented from the overlay window like the media
/// picker (PassthroughWindow must let touches through while it is up).
final class FolderPickerPresenter: NSObject, UIDocumentPickerDelegate {
    static let shared = FolderPickerPresenter()
    private var onPicked: (() -> Void)?

    func present(onPicked: @escaping () -> Void) {
        guard let root = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0 is PassthroughWindow })?.rootViewController else {
            NSLog("iPadUAE folder: no overlay window to present from")
            return
        }
        try? FileManager.default.createDirectory(at: ConfigStore.hardDrivesDir,
                                                 withIntermediateDirectories: true)
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        picker.directoryURL = ConfigStore.hardDrivesDir
        picker.delegate = self
        self.onPicked = onPicked
        OverlayState.shared.modalActive = true
        root.present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController,
                        didPickDocumentsAt urls: [URL]) {
        OverlayState.shared.modalActive = false
        guard let url = urls.first else { return }
        FolderDrives.mountPicked(url)
        onPicked?()
        onPicked = nil
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        OverlayState.shared.modalActive = false
        onPicked = nil
    }
}
