#!/bin/bash

# ==========================================
# 太太之光 V6 终极版：全栈保活看门狗 (V3)
# ==========================================

IP="192.168.3.111"
PROJECT_ROOT="/Users/wangjin/Projects/taitai-light"
FLUTTER_BIN="/Users/wangjin/flutter/bin/flutter"

echo "🚀 [Watchdog] 正在清理旧进程..."
lsof -t -i:3000,5173,56054 | xargs kill -9 2>/dev/null

# 1. 启动后端
echo "📦 [Watchdog] 启动后端 (3000)..."
cd $PROJECT_ROOT/backend
nohup node src/index.js > $PROJECT_ROOT/backend.log 2>&1 &

# 2. 启动管理后台保活
echo "🎨 [Watchdog] 启动管理后台保活 (5173)..."
nohup bash -c "while true; do 
    if ! lsof -i:5173 > /dev/null; then
        echo \"[$(date)] Vite 挂了，正在原地复活...\" >> $PROJECT_ROOT/admin.log
        cd $PROJECT_ROOT/web-admin && npm run dev -- --host 0.0.0.0 >> $PROJECT_ROOT/admin.log 2>&1
    fi
    sleep 3
done" > /dev/null 2>&1 &

# 3. 启动用户端保活
echo "📱 [Watchdog] 启动用户端保活 (56054)..."
nohup bash -c "while true; do 
    if ! lsof -i:56054 > /dev/null; then
        echo \"[$(date)] Flutter 挂了，正在原地复活...\" >> $PROJECT_ROOT/flutter.log
        cd $PROJECT_ROOT/mobile-app && $FLUTTER_BIN run -d web-server --web-port 56054 --web-hostname 0.0.0.0 --web-renderer canvaskit >> $PROJECT_ROOT/flutter.log 2>&1
    fi
    sleep 5
done" > /dev/null 2>&1 &

echo "✅ [Watchdog] 全栈守护已开启！"
echo "⏳ 正在进行首次编译，请等待 15 秒..."
sleep 15

echo "--- 状态自检 ---"
lsof -i:3000,5173,56054
curl -s http://$IP:3000/health || echo "⚠️ 后端尚未就绪"

echo "👉 用户端: http://$IP:56054"
echo "👉 管理端: http://$IP:5173"
