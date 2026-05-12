require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const db = require('./db');
const { protect } = require('./middlewares/auth.middleware');

const app = express();
app.use(cors());
app.use(express.json());
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

// 🚀 V6 统一路由挂载 (严格对齐前端调用)
app.use('/api/auth', require('./routes/auth'));
app.use('/api/stats', require('./routes/stats'));
app.use('/api/reports', require('./routes/reports'));
app.use('/api/posture-assessments', require('./routes/posture-assessments'));
app.use('/api/members', require('./routes/members'));
app.use('/api/cards', require('./routes/cards'));
app.use('/api/member-cards', require('./routes/member-cards'));
app.use('/api/courses', require('./routes/courses'));
app.use('/api/categories', require('./routes/categories'));
app.use('/api/staff/teachers/:teacherId', require('./routes/teacher-schedule'));
app.use('/api/staff', require('./routes/staff'));
app.use('/api/teacher-schedule', require('./routes/teacher-schedule'));
app.use('/api/schedules', require('./routes/schedules'));
app.use('/api/bookings', require('./routes/bookings'));
app.use('/api/appointments', require('./routes/appointments-query'));
app.use('/api/agreements', require('./routes/agreements'));

// 🌟 抢救重点：找回消失的运营模块
app.use('/api/platform', require('./routes/platform'));
app.use('/api/dynamics', require('./routes/dynamics'));
app.use('/api/mall', require('./routes/products')); // 前端通常调 /api/mall
app.use('/api/products', require('./routes/products'));
app.use('/api/practice', require('./routes/video-courses'));
app.use('/api/video-courses', require('./routes/video-courses'));
app.use('/api/comments', require('./routes/comments'));
app.use('/api/likes', require('./routes/likes'));
app.use('/api/forwards', require('./routes/forwards'));
app.use('/api/ratings', require('./routes/ratings'));
app.use('/api/stores', require('./routes/stores'));
app.use('/api/banners', require('./routes/banners'));
app.use('/api/upload', require('./routes/upload'));

// 健康检查
app.get('/health', (req, res) => {
    res.json({ status: 'UP', version: 'V6.Recovery.1' });
});

// 全局错误处理
app.use((err, req, res, next) => {
    console.error('🔥 Server Error:', err);
    res.status(500).json({ success: false, message: 'Internal Server Error' });
});

const PORT = process.env.PORT || 3000;
const HOST = process.env.HOST || '127.0.0.1';
app.listen(PORT, HOST, () => {
    console.log(`🚀 BACKEND RECOVERY SUCCESS ON ${HOST}:${PORT}`);
});
