import Foundation
import AVFoundation

// 对应 Android 端的 FileInfoBean + getVideoList / getVideoDuration / formatDuration。
struct VideoItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let duration: String
}

enum VideoStore {

    /// 录像保存目录： Documents/videos （对应 Android filesDir/videos）
    static func videosDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("videos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    /// 生成新录像文件 URL： <毫秒时间戳>.mp4 （对应 Android System.currentTimeMillis()+".mp4"）
    static func newVideoURL() -> URL {
        let ts = Int(Date().timeIntervalSince1970 * 1000)
        return videosDirectory().appendingPathComponent("\(ts).mp4")
    }

    /// 列出全部 .mp4，按修改时间倒序（对应 Android sortedByDescending { lastModified }）。
    static func listVideos() -> [VideoItem] {
        let dir = videosDirectory()
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: keys) else { return [] }

        let mp4s = files.filter { $0.pathExtension.lowercased() == "mp4" }
        let sorted = mp4s.sorted { a, b in
            let da = (try? a.resourceValues(forKeys: [.contentModificationDateKey]))?
                .contentModificationDate ?? .distantPast
            let db = (try? b.resourceValues(forKeys: [.contentModificationDateKey]))?
                .contentModificationDate ?? .distantPast
            return da > db
        }
        return sorted.map { VideoItem(url: $0, duration: durationString(for: $0)) }
    }

    /// 删除某个录像文件。
    static func delete(_ item: VideoItem) {
        try? FileManager.default.removeItem(at: item.url)
    }

    /// 读取视频时长并格式化为 HH:MM:SS（对应 Android getVideoDuration + formatDuration）。
    static func durationString(for url: URL) -> String {
        let asset = AVURLAsset(url: url)
        let seconds = CMTimeGetSeconds(asset.duration)
        let ms = seconds.isFinite ? Int64(seconds * 1000) : 0
        return formatDuration(ms)
    }

    /// 与 Android formatDuration 完全一致：HH:MM:SS，各段补零两位。
    static func formatDuration(_ millis: Int64) -> String {
        let h = millis / 3_600_000
        let m = (millis % 3_600_000) / 60_000
        let s = (millis % 60_000) / 1000
        func pad(_ v: Int64) -> String { String(format: "%02d", v) }
        return "\(pad(h)):\(pad(m)):\(pad(s))"
    }
}
