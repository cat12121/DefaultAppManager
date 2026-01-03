#!/bin/bash

# DMG 构建脚本
APP_NAME="DefaultAppManager"
VERSION="1.0.0"
DMG_NAME="${APP_NAME}-${VERSION}.dmg"
APP_BUNDLE="build/${APP_NAME}.app"
DMG_TEMP="dmg-temp"
VOLUME_NAME="${APP_NAME}"

echo "🔨 开始构建 DMG 文件..."

# 1. 检查应用是否存在
if [ ! -d "$APP_BUNDLE" ]; then
    echo "❌ 应用包不存在，正在构建..."
    ./build.sh
    if [ $? -ne 0 ]; then
        echo "❌ 构建失败！"
        exit 1
    fi
fi

# 2. 清理旧的临时文件和DMG
echo "🧹 清理旧文件..."
rm -rf "$DMG_TEMP"
rm -f "$DMG_NAME"

# 3. 创建临时目录
echo "📁 创建临时目录..."
mkdir -p "$DMG_TEMP"

# 4. 复制应用到临时目录
echo "📦 复制应用..."
cp -R "$APP_BUNDLE" "$DMG_TEMP/"

# 5. 创建 Applications 链接
echo "🔗 创建 Applications 链接..."
ln -s /Applications "$DMG_TEMP/Applications"

# 6. 创建 DMG
echo "💿 创建 DMG 文件..."
hdiutil create -volname "$VOLUME_NAME" \
               -srcfolder "$DMG_TEMP" \
               -ov \
               -format UDZO \
               "$DMG_NAME"

if [ $? -ne 0 ]; then
    echo "❌ DMG 创建失败！"
    rm -rf "$DMG_TEMP"
    exit 1
fi

# 7. 清理临时文件
echo "🧹 清理临时文件..."
rm -rf "$DMG_TEMP"

# 8. 显示结果
DMG_SIZE=$(du -h "$DMG_NAME" | cut -f1)
echo ""
echo "✅ DMG 构建完成！"
echo "📍 文件位置: $DMG_NAME"
echo "📊 文件大小: $DMG_SIZE"
echo ""
echo "💡 提示：双击 $DMG_NAME 即可打开并安装应用"
