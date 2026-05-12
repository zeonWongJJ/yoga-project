# 太太太之光 - 瑜伽馆约课系统

## 项目结构

- `database/` - MySQL 数据库初始化脚本
- `backend/` - Node.js + Express 后端 API
- `web-admin/` - Vue 3 PC 管理后台
- `mobile-app/` - Flutter 移动端 App（用户端 + 管理端合并）

## 快速启动

### 方式一：Docker 部署（推荐）

```bash
# 启动 MySQL 和后端
cd ~/Projects/taitai-light
docker-compose -f docker/docker-compose.yml up -d

# 启动前端
cd web-admin
npm install
npm run dev
```

访问：
- 后端 API: http://localhost:3000
- PC 后台: http://localhost:5173

### 方式二：本地开发

1. 启动 MySQL（或使用 Docker）
2. 初始化数据库：
   ```bash
   mysql -u root -p < database/init.sql
   ```

3. 启动后端：
   ```bash
   cd backend
   npm install
   cp .env.example .env  # 编辑配置
   npm run dev
   ```

4. 启动前端：
   ```bash
   cd web-admin
   npm install
   npm run dev
   ```

5. 启动 Flutter：
   ```bash
   cd mobile-app
   flutter pub get
   flutter run
   ```

## 技术栈

- 后端: Node.js + Express + MySQL
- PC 后台: Vue 3 + Element UI + Vite
- 移动端: Flutter 3.19 LTS
- 部署: Docker

## 功能模块

- 门店管理
- 员工管理（老师/前台/店长）
- 课程管理（团课/精品课/私教）
- 排课管理（课程表）
- 会员管理
- 会员卡管理（期限卡/次数卡/储值卡）
- 预约管理
- 微信登录