import Foundation
import UIKit

struct MomentComposerDraft: Codable {
    var content: String
    var imageFiles: [String]
    var videoFile: String
    var videoCoverFile: String
    var videoSeconds: Int
    var videoW: Int
    var videoH: Int
    var visibility: String
    var visibleTo: [String]
    var hiddenFrom: [String]
    var remindIds: [String]
    var location: String
    var nearbyVisible: Bool
    var nearbyLat: Double?
    var nearbyLng: Double?
    var requestId: String
    var updatedAt: Double
}

struct MomentComposerDraftSnapshot {
    let draft: MomentComposerDraft
    let images: [UIImage]
    let videoCover: UIImage?
}

/// Keeps unfinished Moments on disk without retaining large image buffers in
/// UserDefaults. Writes are serialized on a utility queue and published with a
/// directory swap, so a background transition cannot leave half a draft.
enum MomentComposerDraftStore {
    private static let queue = DispatchQueue(
        label: "com.yanyu.moment-composer-draft",
        qos: .utility
    )

    static func save(userId: String,
                     content: String,
                     images: [UIImage],
                     video: URL?,
                     videoCover: UIImage?,
                     videoSeconds: Int,
                     videoSize: (w: Int, h: Int)?,
                     visibility: String,
                     visibleTo: [String],
                     hiddenFrom: [String],
                     remindIds: [String],
                     location: String,
                     nearbyVisible: Bool,
                     nearbyLat: Double?,
                     nearbyLng: Double?,
                     requestId: String) async {
        guard !userId.isEmpty else { return }
        await withCheckedContinuation {
            (continuation: CheckedContinuation<Void, Never>) in
            queue.async {
                autoreleasepool {
                    write(
                        userId: userId,
                        content: content,
                        images: images,
                        video: video,
                        videoCover: videoCover,
                        videoSeconds: videoSeconds,
                        videoSize: videoSize,
                        visibility: visibility,
                        visibleTo: visibleTo,
                        hiddenFrom: hiddenFrom,
                        remindIds: remindIds,
                        location: location,
                        nearbyVisible: nearbyVisible,
                        nearbyLat: nearbyLat,
                        nearbyLng: nearbyLng,
                        requestId: requestId
                    )
                    continuation.resume()
                }
            }
        }
    }

    /// Enqueues the same durable write without putting JPEG encoding on the
    /// publish latency path. A later `clear` uses the same serial queue, so a
    /// successful upload can never be followed by a stale draft resurrection.
    static func scheduleSave(userId: String,
                             content: String,
                             images: [UIImage],
                             video: URL?,
                             videoCover: UIImage?,
                             videoSeconds: Int,
                             videoSize: (w: Int, h: Int)?,
                             visibility: String,
                             visibleTo: [String],
                             hiddenFrom: [String],
                             remindIds: [String],
                             location: String,
                             nearbyVisible: Bool,
                             nearbyLat: Double?,
                             nearbyLng: Double?,
                             requestId: String) {
        guard !userId.isEmpty else { return }
        queue.async {
            autoreleasepool {
                write(
                    userId: userId,
                    content: content,
                    images: images,
                    video: video,
                    videoCover: videoCover,
                    videoSeconds: videoSeconds,
                    videoSize: videoSize,
                    visibility: visibility,
                    visibleTo: visibleTo,
                    hiddenFrom: hiddenFrom,
                    remindIds: remindIds,
                    location: location,
                    nearbyVisible: nearbyVisible,
                    nearbyLat: nearbyLat,
                    nearbyLng: nearbyLng,
                    requestId: requestId
                )
            }
        }
    }

    static func load(userId: String) -> MomentComposerDraftSnapshot? {
        guard !userId.isEmpty else { return nil }
        return queue.sync {
            let directory = userDirectory(userId)
            let jsonURL = directory.appendingPathComponent("draft.json")
            guard let data = try? Data(contentsOf: jsonURL),
                  let draft = try? JSONDecoder().decode(
                    MomentComposerDraft.self,
                    from: data
                  ) else {
                return nil
            }

            let images = draft.imageFiles.compactMap { name in
                UIImage(
                    contentsOfFile: directory
                        .appendingPathComponent(name)
                        .path
                )
            }
            let cover = draft.videoCoverFile.isEmpty
                ? nil
                : UIImage(
                    contentsOfFile: directory
                        .appendingPathComponent(draft.videoCoverFile)
                        .path
                )
            var resolved = draft
            if !resolved.videoFile.isEmpty,
               !FileManager.default.fileExists(atPath: resolved.videoFile) {
                resolved.videoFile = ""
            }
            return MomentComposerDraftSnapshot(
                draft: resolved,
                images: images,
                videoCover: cover
            )
        }
    }

    static func clear(userId: String) {
        guard !userId.isEmpty else { return }
        let directory = userDirectory(userId)
        queue.sync {
            try? FileManager.default.removeItem(at: directory)
        }
    }

    private static func write(
        userId: String,
        content: String,
        images: [UIImage],
        video: URL?,
        videoCover: UIImage?,
        videoSeconds: Int,
        videoSize: (w: Int, h: Int)?,
        visibility: String,
        visibleTo: [String],
        hiddenFrom: [String],
        remindIds: [String],
        location: String,
        nearbyVisible: Bool,
        nearbyLat: Double?,
        nearbyLng: Double?,
        requestId: String
    ) {
        let fm = FileManager.default
        guard let root = rootDirectory() else { return }
        let destination = userDirectory(userId)
        let temporary = root.appendingPathComponent(
            ".tmp-\(UUID().uuidString)",
            isDirectory: true
        )
        do {
            try fm.createDirectory(
                at: temporary,
                withIntermediateDirectories: true
            )
            var imageFiles: [String] = []
            for (index, image) in images.prefix(9).enumerated() {
                let name = String(format: "photo-%02d.jpg", index)
                guard let data = image.jpegData(compressionQuality: 0.72) else {
                    continue
                }
                try data.write(
                    to: temporary.appendingPathComponent(name),
                    options: .atomic
                )
                imageFiles.append(name)
            }

            var coverFile = ""
            if let videoCover,
               let data = videoCover.jpegData(compressionQuality: 0.72) {
                coverFile = "video-cover.jpg"
                try data.write(
                    to: temporary.appendingPathComponent(coverFile),
                    options: .atomic
                )
            }

            let draft = MomentComposerDraft(
                content: content,
                imageFiles: imageFiles,
                videoFile: video?.path ?? "",
                videoCoverFile: coverFile,
                videoSeconds: videoSeconds,
                videoW: videoSize?.w ?? 0,
                videoH: videoSize?.h ?? 0,
                visibility: visibility,
                visibleTo: Array(Set(visibleTo)).sorted(),
                hiddenFrom: Array(Set(hiddenFrom)).sorted(),
                remindIds: Array(Set(remindIds)).sorted(),
                location: location,
                nearbyVisible: nearbyVisible,
                nearbyLat: nearbyLat,
                nearbyLng: nearbyLng,
                requestId: requestId.isEmpty ? UUID().uuidString : requestId,
                updatedAt: Date().timeIntervalSince1970
            )
            let encoded = try JSONEncoder().encode(draft)
            try encoded.write(
                to: temporary.appendingPathComponent("draft.json"),
                options: .atomic
            )

            if fm.fileExists(atPath: destination.path) {
                try fm.removeItem(at: destination)
            }
            try fm.moveItem(at: temporary, to: destination)
        } catch {
            try? fm.removeItem(at: temporary)
        }
    }

    private static func rootDirectory() -> URL? {
        let fm = FileManager.default
        guard let base = try? fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) else {
            return nil
        }
        let root = base.appendingPathComponent(
            "chris-moment-drafts",
            isDirectory: true
        )
        try? fm.createDirectory(
            at: root,
            withIntermediateDirectories: true
        )
        return root
    }

    private static func userDirectory(_ userId: String) -> URL {
        let root = rootDirectory() ?? FileManager.default.temporaryDirectory
        let safe = String(userId.map { character in
            character.isLetter || character.isNumber || character == "-"
                || character == "_"
                ? character
                : "_"
        })
        return root.appendingPathComponent(
            safe.isEmpty ? "default" : safe,
            isDirectory: true
        )
    }
}
