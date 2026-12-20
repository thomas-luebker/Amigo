// iCloud Drive sync.
//
// Three sets, each independently useful and independently risky:
//
//   Configuration/*.uae   — tiny text snapshots, always safe to mirror
//   SaveStates/*.uss      — a few MB each; the point of the whole feature
//                           (stop on the iPad, carry on at the Mac)
//   Floppies/HardDrives/CDs/Kickstarts — opt-in, off by default
//
// Media is off by default on purpose: HDFs run to hundreds of megabytes
// and would silently eat a 5 GB free iCloud tier.
//
// Mount exclusion applies to WRITABLE media only — floppies and hard
// drives. A mounted HDF is being written underneath us, so copying it in
// either direction can capture or clobber a half-written image. CDs and
// Kickstarts are read-only to the emulator and are always synced.
//
// The consequence worth knowing: your mounted Workbench HDF is exactly
// the file that will NOT sync while it is mounted. Unmount it (Hard
// Drive → Unmount) and the next pass carries it. Doing better means
// quiescing the emulator mid-session, which is not worth the corruption
// risk on a background timer.
//
// The container is user-visible in Files (NSUbiquitousContainers in
// Info.plist), so "Amigo" appears under iCloud Drive and files can be
// dropped in from a Mac and picked up on the next sync.
//
// All file access goes through NSFileCoordinator: the ubiquity container
// is written by iCloud itself, and an uncoordinated copy can read a file
// that is halfway through being replaced.

import Foundation
import SwiftUI

enum CloudSync {
    static let containerID = "iCloud.de.amiga-imager.uae"

    /// Configurations and save states. On by default — small, and the
    /// reason most people want this at all.
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "icloudSync") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "icloudSync") }
    }

    /// Disk images and ROMs. Off by default: potentially many gigabytes.
    static var syncMedia: Bool {
        get { UserDefaults.standard.bool(forKey: "icloudSyncMedia") }
        set { UserDefaults.standard.set(newValue, forKey: "icloudSyncMedia") }
    }

    /// Whether the container was reachable on the last attempt (false when
    /// the user is signed out of iCloud, or Drive is off for the app).
    private(set) static var available = false

    /// Human-readable outcome of the last sync, for the panel.
    private(set) static var lastSummary: String?

    private static let queue = DispatchQueue(label: "de.amiga-imager.uae.cloudsync",
                                             qos: .utility)
    private static var running = false
    /// Follow-up passes left for files iCloud is still downloading. Bounded
    /// so a download that never completes cannot keep a timer alive.
    private static var followUps = 0
    private static let maxFollowUps = 4

    /// A folder that participates in the sync.
    private struct Folder {
        let name: String
        let extensions: Set<String>
        /// Skip files the running machine has mounted.
        let mountSensitive: Bool
    }

    private static let baseFolders = [
        Folder(name: "Configuration", extensions: ["uae"], mountSensitive: false),
        Folder(name: "SaveStates", extensions: ["uss"], mountSensitive: false),
    ]

    private static let mediaFolders = [
        Folder(name: "Floppies",
               extensions: ["adf", "adz", "dms", "ipf", "zip", "gz", "lha", "lzh", "lzx", "7z"],
               mountSensitive: true),
        Folder(name: "HardDrives", extensions: ["hdf", "hdz", "vhd"], mountSensitive: true),
        // CDs and ROMs are read-only media: the emulator never writes
        // them, so there is no in-flight write to race against and no
        // reason to skip them just because they are currently in use.
        Folder(name: "CDs",
               extensions: ["cue", "bin", "ccd", "img", "sub", "mds", "mdf", "nrg", "iso", "chd"],
               mountSensitive: false),
        Folder(name: "Kickstarts",
               extensions: ["rom", "bin", "a500", "a600", "a1200", "a4000"],
               mountSensitive: false),
    ]

    /// Files that are never mirrored: the live config the core rewrites
    /// constantly, and the crash-recovery snapshot, which is meaningful
    /// only on the device that wrote it.
    private static let neverSync: Set<String> = ["default.uae", ".last-good.uae", ".restart.uae"]

    /// iCloud's own per-file ceiling is 50 GB, but anything this large in
    /// an Amiga folder is a mistake worth not acting on.
    private static let maxFileBytes: Int64 = 4 * 1024 * 1024 * 1024

    // MARK: Entry points

    /// Full sync. Completion runs on the main thread with `true` when
    /// local files changed and the pickers should re-read their folders.
    static func sync(completion: ((Bool) -> Void)? = nil) {
        guard enabled else { completion?(false); return }
        // Overlapping passes would fight over the same files; a sync that
        // arrives while one is running is simply dropped, and the next
        // trigger (foreground, save, launch) picks the work up.
        queue.async {
            guard !running else {
                DispatchQueue.main.async { completion?(false) }
                return
            }
            running = true
            let (changed, pending) = syncBlocking()
            running = false
            scheduleFollowUp(pending: pending)
            DispatchQueue.main.async { completion?(changed) }
        }
    }

    /// A pass only asks iCloud for missing files; it cannot copy them until
    /// they land. Without a second pass they would sit in the container
    /// until the next foreground, which on a fresh device reads as "sync
    /// does nothing" (issue #3).
    private static func scheduleFollowUp(pending: Int) {
        guard pending > 0 else { followUps = 0; return }
        guard followUps < maxFollowUps else { return }
        followUps += 1
        queue.asyncAfter(deadline: .now() + 20) { sync() }
    }

    /// Propagate a local delete, so the file does not resurrect from the
    /// cloud copy on the next pass.
    static func pushDelete(name: String, folder: String = "Configuration") {
        guard enabled else { return }
        queue.async {
            guard let remote = remoteURL(folder) else { return }
            let target = remote.appendingPathComponent(name)
            coordinateWrite(target) { url in
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    // MARK: Container

    private static func containerURL() -> URL? {
        FileManager.default.url(forUbiquityContainerIdentifier: containerID)
    }

    private static func remoteURL(_ folder: String) -> URL? {
        containerURL()?
            .appendingPathComponent("Documents", isDirectory: true)
            .appendingPathComponent(folder, isDirectory: true)
    }

    // MARK: Coordination helpers

    private static func coordinateRead(_ url: URL, _ body: (URL) -> Void) {
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { body($0) }
    }

    private static func coordinateWrite(_ url: URL, _ body: (URL) -> Void) {
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &error) { body($0) }
    }

    /// Coordinated copy that replaces the destination atomically.
    private static func copy(from src: URL, to dst: URL) -> Bool {
        var ok = false
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: src, options: [],
                                       writingItemAt: dst, options: .forReplacing,
                                       error: &error) { readURL, writeURL in
            let fm = FileManager.default
            try? fm.removeItem(at: writeURL)
            do {
                try fm.copyItem(at: readURL, to: writeURL)
                ok = true
            } catch {
                NSLog("iPadUAE cloud: copy failed %@ (%@)",
                      readURL.lastPathComponent, String(describing: error))
            }
        }
        return ok
    }

    // MARK: The pass

    /// Returns whether local files changed, and how many cloud files are
    /// still downloading.
    private static func syncBlocking() -> (Bool, Int) {
        // Logged either way: a silent early return here is indistinguishable
        // from a successful no-op pass, which cost real debugging time.
        guard let container = containerURL() else {
            available = false
            lastSummary = "iCloud unavailable — sign in to iCloud Drive."
            NSLog("iPadUAE cloud: container %@ did not resolve — signed out of iCloud, iCloud Drive off for the app, or the entitlement is missing", containerID)
            return (false, 0)
        }
        available = true
        NSLog("iPadUAE cloud: container at %@", container.path)

        // Read the live config once; mount checks are substring tests
        // against it, which catches every form a path appears in
        // (floppyN=, hardfile2=…,path,…, cdimage0=, kickstart_rom_file=).
        let configText = (try? String(contentsOf: ConfigStore.configURL, encoding: .utf8)) ?? ""

        var folders = baseFolders
        if syncMedia { folders += mediaFolders }

        var changedLocal = false
        var pushed = 0, pulled = 0, skipped = 0, pending = 0

        for folder in folders {
            let result = syncFolder(folder, configText: configText)
            changedLocal = changedLocal || result.changedLocal
            pushed += result.pushed
            pulled += result.pulled
            skipped += result.skipped
            pending += result.pending
        }

        var parts: [String] = []
        if pushed > 0 { parts.append("\(pushed) up") }
        if pulled > 0 { parts.append("\(pulled) down") }
        if pending > 0 { parts.append("\(pending) downloading") }
        if skipped > 0 { parts.append("\(skipped) in use, skipped") }
        lastSummary = parts.isEmpty ? "Up to date" : parts.joined(separator: " · ")
        NSLog("iPadUAE cloud: %@", lastSummary ?? "")
        return (changedLocal, pending)
    }

    private struct FolderResult {
        var changedLocal = false
        var pushed = 0
        var pulled = 0
        var skipped = 0
        var pending = 0
    }

    private static func syncFolder(_ folder: Folder, configText: String) -> FolderResult {
        var result = FolderResult()
        let fm = FileManager.default
        guard let remote = remoteURL(folder.name) else { return result }

        let local = ConfigStore.winuaeDir.appendingPathComponent(folder.name, isDirectory: true)
        try? fm.createDirectory(at: local, withIntermediateDirectories: true)
        coordinateWrite(remote) { url in
            try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        }

        let locals = index(local, folder)
        let remotes = index(remote, folder)

        // Ask iCloud to materialize anything still in the cloud. Those
        // entries are picked up on a follow-up pass, once local.
        for entry in remotes.values where !entry.current {
            do {
                try fm.startDownloadingUbiquitousItem(at: entry.url)
                result.pending += 1
            } catch {
                NSLog("iPadUAE cloud: download request failed %@ (%@)",
                      entry.url.lastPathComponent, String(describing: error))
            }
        }

        func inUse(_ name: String) -> Bool {
            folder.mountSensitive && configText.contains(name)
        }

        // Local → cloud. The 1s slack absorbs the mtime drift a copy
        // introduces, so a file does not ping-pong between devices.
        for (name, entry) in locals {
            if inUse(name) { result.skipped += 1; continue }
            guard entry.size <= maxFileBytes else { continue }
            let target = remote.appendingPathComponent(name)
            if let cloud = remotes[name] {
                guard entry.modified > cloud.modified.addingTimeInterval(1) else { continue }
            }
            if copy(from: entry.url, to: target) { result.pushed += 1 }
        }

        // Cloud → local.
        for (name, entry) in remotes {
            if inUse(name) { result.skipped += 1; continue }
            guard entry.downloaded, entry.size <= maxFileBytes else { continue }
            let target = local.appendingPathComponent(name)
            if let mine = locals[name] {
                guard entry.modified > mine.modified.addingTimeInterval(1) else { continue }
            }
            if copy(from: entry.url, to: target) {
                result.pulled += 1
                result.changedLocal = true
            }
        }
        return result
    }

    // MARK: Directory indexing

    private struct Entry {
        let url: URL
        let modified: Date
        let size: Int64
        let downloaded: Bool
        /// Downloaded and the latest version; anything else gets a
        /// download request.
        let current: Bool
    }

    /// Map of filename → entry for the syncable files in `dir`.
    ///
    /// A file that iCloud has not downloaded yet is either listed under its
    /// real name with a downloading status other than current (current
    /// iOS), or under a placeholder name (".Disk.adf.icloud", older iOS).
    /// Both are indexed under the real name so they still compare against
    /// the local copy, but flagged undownloaded so nothing tries to read
    /// them. The old code only recognised the placeholder form, so on a
    /// second device nothing was ever requested and nothing came down.
    private static func index(_ dir: URL, _ folder: Folder) -> [String: Entry] {
        var map: [String: Entry] = [:]
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey,
                                      .ubiquitousItemDownloadingStatusKey, .isDirectoryKey]
        guard let entries = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: keys,
            options: [.skipsSubdirectoryDescendants]) else { return map }

        for url in entries {
            let raw = url.lastPathComponent
            let placeholder = raw.hasSuffix(".icloud") && raw.hasPrefix(".")
            let name = placeholder
                ? String(raw.dropFirst().dropLast(".icloud".count))
                : raw
            guard !neverSync.contains(name) else { continue }
            guard folder.extensions.contains((name as NSString).pathExtension.lowercased()) else {
                continue
            }
            let values = try? url.resourceValues(forKeys: Set(keys))
            if values?.isDirectory == true { continue }
            let status = values?.ubiquitousItemDownloadingStatus
            let downloaded = !placeholder
                && (status == nil || status == .current || status == .downloaded)
            map[name] = Entry(url: placeholder ? dir.appendingPathComponent(name) : url,
                              modified: values?.contentModificationDate ?? .distantPast,
                              size: Int64(values?.fileSize ?? 0),
                              downloaded: downloaded,
                              current: downloaded && status != .downloaded)
        }
        return map
    }
}

/// iCloud panel: what is synced, whether the container is reachable, and
/// a manual pass for when someone has just dropped a file in on the Mac.
struct CloudPanel: View {
    let onDone: () -> Void
    @State private var enabled = CloudSync.enabled
    @State private var syncMedia = CloudSync.syncMedia
    @State private var busy = false
    @State private var summary = CloudSync.lastSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("iCloud").font(.headline)
            }

            Text("Keeps your setups and save states on every device signed in to the same iCloud account. The folder is visible in Files › iCloud Drive › Amigo.")
                .font(.footnote).foregroundStyle(Color.note)

            Toggle("Sync setups & save states", isOn: $enabled)
                .font(.subheadline)
                .onChange(of: enabled) { _, on in
                    CloudSync.enabled = on
                    if on { runSync() }
                }

            Toggle("Also sync disks, hard drives & ROMs", isOn: $syncMedia)
                .font(.subheadline)
                .disabled(!enabled)
                .onChange(of: syncMedia) { _, on in
                    CloudSync.syncMedia = on
                    if on { runSync() }
                }
            Text("Disk images are large — a few hard drives can fill a free iCloud plan. CDs and ROMs always sync. A floppy or hard drive the Amiga has mounted is skipped while it is mounted, so it can't be copied mid-write — unmount it and the next sync carries it.")
                .font(.caption).foregroundStyle(Color.note)

            Divider().padding(.vertical, 2)

            HStack(spacing: 8) {
                Image(systemName: CloudSync.available ? "checkmark.icloud" : "exclamationmark.icloud")
                    .foregroundStyle(CloudSync.available ? AnyShapeStyle(.red) : AnyShapeStyle(Color.note))
                Text(summary ?? "Not synced yet")
                    .font(.caption)
                    .foregroundStyle(Color.note)
                Spacer()
            }

            Button(action: runSync) {
                Text(busy ? "Syncing…" : "Sync Now")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(enabled && !busy ? 0.9 : 0.5),
                                in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .disabled(!enabled || busy)
        }
    }

    private func runSync() {
        guard !busy else { return }
        busy = true
        CloudSync.sync { _ in
            busy = false
            summary = CloudSync.lastSummary
        }
    }
}
