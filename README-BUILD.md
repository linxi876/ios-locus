# Locus fork（定位模拟）

本目录基于 [ChrisMack32/Locus](https://github.com/ChrisMack32/Locus)（MIT）修改。

## 新增

- `Places` 页面新增 **西校区** 默认轨迹（46 个点）；
- 速度档位改为：
  - 步行 5 km/h
  - 快走 6.5 km/h
  - 跑步 10.8 km/h（默认）
  - 骑行 18 km/h
  - 开车 40 km/h
- 其余功能沿用 Locus：地图选点、路线规划、摇杆、后台保活、iOS 27 本机配对。

## 构建未签名 IPA

把本目录推送到 GitHub 仓库，Actions 会自动运行 `Build unsigned IPA`，在 Artifacts 下载 `Locus-unsigned-ipa`。

本地 macOS：

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project Locus.xcodeproj -scheme Locus -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" -derivedDataPath build
mkdir -p Payload && cp -R build/Build/Products/Release-iphoneos/Locus.app Payload/
zip -r Locus-unsigned.ipa Payload
```

侧载前 iPhone 需要安装 LocalDevVPN，并按 Locus 的设置流程配对（iOS 27 可在 App 内 Pair on this iPhone）。
