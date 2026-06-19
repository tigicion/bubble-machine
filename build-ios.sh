#!/bin/bash
# 吹泡泡机 - iOS 模拟器构建 & 启动 (手动打包 .app bundle)
# SwiftPM 的 executable product 不会自动生成 .app 包,需要手动打包

set -euo pipefail

BUNDLE_ID="com.bubblemachine.app"
BUNDLE_NAME="吹泡泡机"
SCHEME="BubbleMachine"
ACTION="${1:-run}"

# 找可用 iPad 模拟器
DEST_ID=$(xcrun simctl list devices available | grep -i "ipad" | head -1 | grep -oE '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}')
if [ -z "$DEST_ID" ]; then
    echo "❌ 没有可用的 iPad 模拟器"
    exit 1
fi

echo "📱 模拟器: $DEST_ID"
echo "🔨 构建..."

xcodebuild \
    -scheme "$SCHEME" \
    -destination "platform=iOS Simulator,id=$DEST_ID" \
    PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO \
    build 2>&1 | grep -E "(BUILD|error:|❌)" || true

# 找可执行文件
EXEC_DIR=$(find ~/Library/Developer/Xcode/DerivedData/game-*/Build/Products/Debug-iphonesimulator -name "BubbleMachine" -type f -not -name "*.swiftmodule" -not -name "*.swiftdoc" -not -name "*.swiftsourceinfo" 2>/dev/null | head -1)

if [ -z "$EXEC_DIR" ]; then
    echo "❌ 找不到可执行文件"
    exit 1
fi

BUILD_DIR=$(dirname "$EXEC_DIR")
APP_PATH="$BUILD_DIR/$BUNDLE_ID.app"

echo "📦 打包 .app bundle: $APP_PATH"

# 创建 .app bundle 结构
rm -rf "$APP_PATH"
mkdir -p "$APP_PATH"

# 复制可执行文件
cp "$EXEC_DIR" "$APP_PATH/BubbleMachine"
chmod +x "$APP_PATH/BubbleMachine"

# 生成 Info.plist
cat > "$APP_PATH/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>
    <string>$BUNDLE_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$BUNDLE_NAME</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleExecutable</key>
    <string>BubbleMachine</string>
    <key>UIRequiredDeviceCapabilities</key>
    <array><string>arm64</string></array>
    <key>UILaunchScreen</key>
    <dict/>
    <key>LSRequiresIPhoneOS</key>
    <true/>
</dict>
</plist>
PLIST

echo "✅ 打包完成"

if [ "$ACTION" = "run" ]; then
    echo "📲 启动模拟器..."
    xcrun simctl boot "$DEST_ID" 2>/dev/null || true
    open -a Simulator
    sleep 2
    
    echo "📦 安装..."
    xcrun simctl install "$DEST_ID" "$APP_PATH"
    
    echo "▶️  启动!"
    xcrun simctl launch "$DEST_ID" "$BUNDLE_ID"
    
    echo "🎉 完成!"
fi
