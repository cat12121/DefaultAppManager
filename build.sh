#!/bin/bash

# 构建脚本
APP_NAME="DefaultAppManager"
VERSION="1.0.0"

echo "开始构建 $APP_NAME..."

# 1. 构建应用
echo "正在编译..."
swift build -c release

if [ $? -ne 0 ]; then
    echo "构建失败！"
    exit 1
fi

# 2. 创建.app目录结构
echo "正在打包..."
APP_BUNDLE="build/$APP_NAME.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# 3. 复制可执行文件
if [ -f ".build/release/$APP_NAME" ]; then
    cp .build/release/$APP_NAME "$APP_BUNDLE/Contents/MacOS/"
    chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
else
    echo "❌ 错误：找不到可执行文件 .build/release/$APP_NAME"
    exit 1
fi

# 4. 复制Info.plist
cp Info.plist "$APP_BUNDLE/Contents/"

# 5. 更新Info.plist，添加图标配置
/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP_BUNDLE/Contents/Info.plist" 2>/dev/null

# 6. 生成图标集
echo "正在生成图标..."
mkdir -p "$APP_BUNDLE/Contents/Resources/AppIcon.iconset"
sips -z 16 16 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_16x16.png"
sips -z 32 32 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_16x16@2x.png"
sips -z 32 32 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_32x32.png"
sips -z 64 64 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_32x32@2x.png"
sips -z 128 128 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_128x128.png"
sips -z 256 256 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_128x128@2x.png"
sips -z 256 256 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_256x256.png"
sips -z 512 512 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_256x256@2x.png"
sips -z 512 512 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_512x512.png"
sips -z 1024 1024 icon.png --out "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/icon_512x512@2x.png"

# 7. 创建图标集配置
cat > "$APP_BUNDLE/Contents/Resources/AppIcon.iconset/Contents.json" << 'ICONJSON'
{
  "images" : [
    {
      "filename" : "icon_16x16.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "16x16"
    },
    {
      "filename" : "icon_16x16@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "16x16"
    },
    {
      "filename" : "icon_32x32.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "32x32"
    },
    {
      "filename" : "icon_32x32@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "32x32"
    },
    {
      "filename" : "icon_128x128.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "128x128"
    },
    {
      "filename" : "icon_128x128@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "128x128"
    },
    {
      "filename" : "icon_256x256.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "256x256"
    },
    {
      "filename" : "icon_256x256@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "256x256"
    },
    {
      "filename" : "icon_512x512.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "512x512"
    },
    {
      "filename" : "icon_512x512@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "512x512"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
ICONJSON

# 8. 转换为icns
/usr/bin/iconutil -c icns "$APP_BUNDLE/Contents/Resources/AppIcon.iconset" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

echo "✅ 构建完成！"
echo "📍 应用位置: $APP_BUNDLE"
echo "📊 大小: $(du -sh "$APP_BUNDLE" | cut -f1)"
