# 课脉 · ClassPulse Android 客户端（Flutter 0.2.0+3）

已集成完整真实后端 API、WebSocket 跨端同步、IndexedDB 多节离线队列、KaTeX 数学公式复盘、每日学习时长与学习周报，以及 `JavaScriptChannel('ClassPulseNative')` 原生麦克风录音（16kHz 单声道 WAV）与相机拍板书桥接。

---

## 方式一：GitHub Actions 免费云端一键编译 Release APK（本机无需装 Flutter / Android SDK）

本目录总大小仅约 **5.6 MB**，不含任何后端密钥，且已内置 `.github/workflows/build-android-apk.yml`。

1. 在 GitHub 新建一个**空仓库**（私有 Private 或公开 Public 均可，如 `classpulse-android`，不要勾选 README/.gitignore）。
2. 在本目录下打开 PowerShell，把代码推送上去（仓库已在本地初始化好首个提交）：
   ```powershell
   cd "E:\研究生\比赛\软件创新大赛\ClassPulse_整合工程\mobile_app\classpulse_demo"
   git remote add origin https://github.com/<你的用户名>/<仓库名>.git
   git push -u origin main
   ```
3. 打开 GitHub 仓库顶部的 **Actions** 页面 → 点进 **Build ClassPulse Android APK (v0.2.0)** → 等约 3～5 分钟绿勾完成 → 在页面最下方 **Artifacts** 下载 **`ClassPulse-Android-v0.2.0-APK`** 解压即可拿到：
   - `ClassPulse-v0.2.0-arm64-release.apk`（主流安卓真机推荐，体积更小）
   - `ClassPulse-v0.2.0-release.apk`（全架构通用版，含模拟器）

---

## 方式二：安装到手机后连接后端演示

1. 电脑启动 Docker Desktop 并双击根目录的 `启动课脉_局域网双端联调.cmd`（终端会打印本机局域网地址，例如 `http://192.168.1.20:8000`）。
2. 手机与电脑连同一个 Wi-Fi 或手机热点，打开安装的「课脉」APP。
3. 在登录页点击「服务器配置」（或在登录后「我的 → 设置 → 配置后端服务器地址」），填入终端显示的 `http://<电脑局域网IP>:8000`，点击「测试连接并保存」，再登录 `student_01` / `123456` 即可完整联调！

---

## 方式三：本地打包（仅限已安装 Flutter >= 3.47 与 Android SDK 的电脑）

```cmd
build-release.cmd
```
