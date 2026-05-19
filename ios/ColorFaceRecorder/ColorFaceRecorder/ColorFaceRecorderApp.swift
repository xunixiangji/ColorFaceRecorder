import SwiftUI

// 原 Android 应用 "ModelArts" (com.example.composemodelarts) 的 iOS 原生重写。
// 功能完全一致：全屏循环变色 + 前置摄像头圆形预览录像 + 录制列表回放。
// 该应用不联网，全部为设备本地功能。

@main
struct ColorFaceRecorderApp: App {
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                HomeView()
            }
        }
    }
}
