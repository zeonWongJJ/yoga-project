const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const { protect } = require('../middlewares/auth.middleware');

function requireAdmin(req, res, next) {
    if (req.user?.type !== 'admin') {
        return res.status(403).json({ success: false, message: '仅管理员可操作' });
    }
    next();
}

// 配置存储引擎
const storage = multer.diskStorage({
    destination: function (req, file, cb) {
        cb(null, path.join(__dirname, '../../uploads/'));
    },
    filename: function (req, file, cb) {
        const uniqueSuffix = uuidv4();
        cb(null, uniqueSuffix + path.extname(file.originalname));
    }
});

const upload = multer({ 
    storage: storage,
    limits: { fileSize: 5 * 1024 * 1024 }, // 限制 5MB
});

// 🌟 统一上传接口
router.post('/', protect, requireAdmin, upload.single('file'), (req, res) => {
    if (!req.file) {
        return res.status(400).json({ success: false, message: '请选择要上传的文件' });
    }

    // 返回可访问的 URL 路径
    const fileUrl = `/uploads/${req.file.filename}`;
    res.json({
        success: true,
        url: fileUrl,
        filename: req.file.filename,
        originalName: req.file.originalname
    });
});

module.exports = router;
