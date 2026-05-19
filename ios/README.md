# ColorFaceRecorder（iOS 版）

这是 Android 应用 **ModelArts**（`3.apk`，`com.example.composemodelarts`）的 iOS 原生重写，
功能与原应用一致，且与原应用一样**完全不联网**、全部为设备本地功能。

## 功能对照

| Android 原功能 | iOS 实现 |
|---|---|
| 主页「开始」按钮 + 相机/录音权限申请 | `HomeView.swift` |
| 「录制列表」按修改时间倒序、显示时长 HH:MM:SS、点击回放 | `HomeView.swift` + `VideoStore.swift` |
| 全屏每 1 秒循环 4 色（粉/绿/黄/紫）、强制最大亮度 | `RecordView.swift` |
| 圆形前置摄像头预览 + 提示文字 | `CameraPreview.swift` + `RecordView.swift` |
| 最高画质录像，保存到 `videos/时间戳.mp4`，并存入系统相册 | `CameraRecorder.swift` |
| 返回弹「是否要退出?」确认（确定则取消录制并删除文件） | `RecordView.swift` |
| 视频回放（自动播放、左上返回） | `PlayerView.swift` |

4 种颜色与原应用完全相同：`#E7478D` `#2EB346` `#E9CA21` `#3E1CC0`。

## 在 Mac 上构建

1. 用 Xcode 15+ 打开 `ColorFaceRecorder/ColorFaceRecorder.xcodeproj`
2. 选中真机或模拟器，点运行（真机需在 Signing & Capabilities 选你的 Apple ID 团队）

## 用 GitHub Actions 自动构建（无需 Mac）

仓库根目录已带 `.github/workflows/build-ios.yml`。把整个项目推到 GitHub 后：
- Actions 会在 GitHub 的 macOS 服务器上自动编译
- 在对应运行记录的 **Artifacts** 里可下载 `ColorFaceRecorder-unsigned-ipa`

> ⚠️ 该 IPA 是**未签名**的。iOS 不像安卓能直接装 APK：
> - 免费 Apple ID + AltStore/Sideloadly 侧载：可装，但每 7 天要重签一次
> - 付费 Apple 开发者账号（$99/年）：可做正式签名、长期安装
> 仅靠 GitHub 无法绕过苹果的签名机制。
