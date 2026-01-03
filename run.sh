#!/bin/bash

# 应用名称
APP_NAME="DefaultAppManager"

# 停止正在运行的旧版本应用
echo "正在检查并停止旧版本应用..."
if pgrep -x "$APP_NAME" > /dev/null; then
    echo "发现正在运行的旧版本应用，正在停止..."
    pkill -x "$APP_NAME"
fi

# 检查是否已构建
if [ ! -f ".build/release/DefaultAppManager" ]; then
    echo "应用未构建，正在构建..."
    swift build -c release
fi

# 运行应用
echo "正在运行应用..."
if [ -f ".build/release/DefaultAppManager" ]; then
    .build/release/DefaultAppManager
else
    echo "构建失败！"
    exit 1
fi
