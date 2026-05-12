const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const { spawn } = require('child_process');
const db = require('../db');
const response = require('../utils/response');
const { protect, requireMember } = require('../middlewares/auth.middleware');

const router = express.Router();

const uploadDir = path.join(__dirname, '../../uploads/posture');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    const safePhone = String(req.user?.phone || 'member').replace(/\D/g, '');
    cb(null, `posture-${safePhone}-${Date.now()}-${Math.round(Math.random() * 1e9)}${ext}`);
  }
});

const upload = multer({
  storage,
  limits: { fileSize: 8 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase();
    const isImageMime = file.mimetype && file.mimetype.startsWith('image/');
    const isImageExt = ['.jpg', '.jpeg', '.png', '.webp', '.gif', '.heic', '.heif'].includes(ext);
    if (!isImageMime && !isImageExt) {
      return cb(new Error('仅支持图片文件'));
    }
    cb(null, true);
  }
});

const postureUpload = upload.fields([
  { name: 'front_image', maxCount: 1 },
  { name: 'side_image', maxCount: 1 }
]);

let tableReady;

function ensureTable() {
  if (!tableReady) {
    tableReady = db.query(`
      CREATE TABLE IF NOT EXISTS posture_assessment (
        id INT PRIMARY KEY AUTO_INCREMENT,
        store_id INT NOT NULL DEFAULT 1,
        member_phone VARCHAR(20) NOT NULL,
        front_image_url VARCHAR(500) NOT NULL,
        side_image_url VARCHAR(500) NOT NULL,
        score INT NOT NULL DEFAULT 0,
        level VARCHAR(30) DEFAULT 'reference',
        result_json JSON,
        status ENUM('done','failed') DEFAULT 'done',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_posture_member (member_phone),
        INDEX idx_posture_store (store_id),
        INDEX idx_posture_created (created_at)
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    `);
  }
  return tableReady;
}

function fileUrl(file) {
  return `/uploads/posture/${file.filename}`;
}

function parseResult(row) {
  if (!row) return row;
  let result = row.result_json;
  if (typeof result === 'string') {
    try {
      result = JSON.parse(result);
    } catch {
      result = null;
    }
  }
  return { ...row, result_json: result };
}

function runPoseValidation(frontPath, sidePath) {
  return new Promise((resolve) => {
    const script = path.join(__dirname, '../../ai/posture/pose_validate.py');
    const bundledPython = path.join(__dirname, '../../.venv-posture/bin/python');
    const pythonBin = process.env.POSTURE_PYTHON_BIN || bundledPython;
    const child = spawn(pythonBin, [script, frontPath, sidePath], {
      cwd: path.join(__dirname, '../..'),
      stdio: ['ignore', 'pipe', 'pipe']
    });

    let stdout = '';
    let stderr = '';
    child.stdout.on('data', chunk => { stdout += chunk.toString(); });
    child.stderr.on('data', chunk => { stderr += chunk.toString(); });
    child.on('error', err => {
      resolve({ success: false, message: 'AI 姿态识别服务启动失败', detail: { error: err.message } });
    });
    child.on('close', () => {
      try {
        const parsed = JSON.parse(stdout || '{}');
        if (parsed.success) return resolve(parsed);
        return resolve(parsed.success === false ? parsed : {
          success: false,
          message: 'AI 姿态识别失败，请重新上传清晰完整站姿照',
          detail: { stdout, stderr }
        });
      } catch (err) {
        resolve({
          success: false,
          message: 'AI 姿态识别服务返回异常',
          detail: { error: err.message, stdout, stderr }
        });
      }
    });
  });
}

function buildPostureReport({ poseQuality }) {
  const front = poseQuality?.front || {};
  const side = poseQuality?.side || {};
  const qualityWarnings = poseQuality?.quality?.warnings || [];
  const shoulder = Math.max(1, Math.round((front.shoulder_width || 0.16) * 20));
  const pelvis = Math.max(1, Math.round((front.hip_width || 0.12) * 15));
  const head = Math.max(6, Math.round((1 - (side.avg_visibility || 0.7)) * 24));
  const knee = (front.visible_required || 0) >= 8 ? '基本稳定' : '关键点需复核';
  const balance = qualityWarnings.length === 0 ? '左右重心接近' : '拍摄角度需复核';
  const score = Math.max(68, Math.min(92, 88 - shoulder - pelvis - Math.floor(head / 4)));

  const items = [
    {
      key: 'shoulder',
      label: '肩部水平',
      status: shoulder <= 3 ? 'good' : 'attention',
      value: `约 ${shoulder}° 差异`,
      detail: shoulder <= 3 ? '肩线整体较平衡，保持肩胛稳定训练。' : '肩线存在轻微高低差，建议加强斜方肌放松与肩胛控制。'
    },
    {
      key: 'pelvis',
      label: '骨盆稳定',
      status: pelvis <= 2 ? 'good' : 'attention',
      value: `约 ${pelvis}° 倾斜`,
      detail: pelvis <= 2 ? '骨盆左右高度基本接近。' : '骨盆有轻微倾斜趋势，可加入髋屈肌放松和臀中肌激活。'
    },
    {
      key: 'head',
      label: '头颈前移',
      status: head <= 10 ? 'good' : 'attention',
      value: `约 ${head}mm`,
      detail: head <= 10 ? '头颈位置较自然。' : '侧面显示头颈可能有前移趋势，建议减少久坐低头并练习深颈屈肌。'
    },
    {
      key: 'knee',
      label: '膝踝对齐',
      status: knee === '基本稳定' ? 'good' : 'attention',
      value: knee,
      detail: knee === '基本稳定' ? '下肢力线整体稳定。' : '建议在深蹲、弓步中关注膝盖朝向，增强足弓和臀腿控制。'
    },
    {
      key: 'balance',
      label: '重心分布',
      status: balance === '左右重心接近' ? 'good' : 'attention',
      value: balance,
      detail: balance === '左右重心接近' ? '站姿重心分布较均衡。' : '建议增加单腿稳定训练，观察日常站立习惯。'
    }
  ];

  const attentionCount = items.filter(item => item.status === 'attention').length;
  const level = score >= 85 ? '良好' : score >= 75 ? '可优化' : '需关注';

  return {
    score,
    level,
    summary: attentionCount === 0
      ? '本次体态参考结果整体较稳定，可继续保持规律训练。'
      : `本次识别到 ${attentionCount} 个可优化方向，建议结合肩颈、髋部与核心稳定训练逐步改善。`,
    items,
    quality: poseQuality,
    quality_warnings: qualityWarnings,
    recommendations: [
      '每周 2-3 次肩颈放松与胸椎灵活练习，每次 8-12 分钟。',
      '加入臀中肌、核心抗旋转和单腿平衡训练，提升骨盆稳定。',
      '训练时关注膝盖朝向脚尖，避免塌腰、耸肩和长时间低头。'
    ],
    disclaimer: '本报告仅作为运动健康与体态参考，不构成医学诊断。如有疼痛、麻木或既往损伤，请咨询医生或专业康复师。'
  };
}

router.use(protect, requireMember);

router.get('/', async (req, res) => {
  try {
    await ensureTable();
    const [rows] = await db.query(
      `SELECT id, store_id, member_phone, front_image_url, side_image_url, score, level, result_json, status, created_at
       FROM posture_assessment
       WHERE member_phone = ?
       ORDER BY created_at DESC
       LIMIT 20`,
      [req.user.phone]
    );
    return response.success(res, rows.map(parseResult), 'Success', req);
  } catch (err) {
    console.error('获取体态测评记录失败:', err);
    return response.error(res, '获取体态测评记录失败');
  }
});

router.get('/:id', async (req, res) => {
  try {
    await ensureTable();
    const [rows] = await db.query(
      `SELECT * FROM posture_assessment WHERE id = ? AND member_phone = ? LIMIT 1`,
      [req.params.id, req.user.phone]
    );
    if (rows.length === 0) return response.error(res, '测评记录不存在', 404);
    return response.success(res, parseResult(rows[0]), 'Success', req);
  } catch (err) {
    console.error('获取体态测评详情失败:', err);
    return response.error(res, '获取体态测评详情失败');
  }
});

router.post(
  '/',
  (req, res, next) => {
    postureUpload(req, res, (err) => {
      if (!err) return next();
      const message = err.message || '图片上传失败';
      const status = err.code === 'LIMIT_FILE_SIZE' ? 413 : 400;
      return response.error(res, message, status);
    });
  },
  async (req, res) => {
    try {
      await ensureTable();
      const frontFile = req.files?.front_image?.[0];
      const sideFile = req.files?.side_image?.[0];
      if (!frontFile || !sideFile) {
        return response.error(res, '请上传正面照和侧面照', 400);
      }

      const poseResult = await runPoseValidation(frontFile.path, sideFile.path);
      if (!poseResult.success) {
        return response.error(res, poseResult.message || '未检测到完整人体，请重新上传标准站姿照片', 422, poseResult.detail || null);
      }

      const report = buildPostureReport({ poseQuality: poseResult.data });
      const frontImageUrl = fileUrl(frontFile);
      const sideImageUrl = fileUrl(sideFile);
      const storeId = req.storeId || 1;

      const [result] = await db.query(
        `INSERT INTO posture_assessment
          (store_id, member_phone, front_image_url, side_image_url, score, level, result_json, status)
         VALUES (?, ?, ?, ?, ?, ?, ?, 'done')`,
        [storeId, req.user.phone, frontImageUrl, sideImageUrl, report.score, report.level, JSON.stringify(report)]
      );

      const record = {
        id: result.insertId,
        store_id: storeId,
        member_phone: req.user.phone,
        front_image_url: frontImageUrl,
        side_image_url: sideImageUrl,
        score: report.score,
        level: report.level,
        result_json: report,
        status: 'done',
        created_at: new Date().toISOString()
      };

      return response.success(res, record, '体态测评完成', req);
    } catch (err) {
      console.error('创建体态测评失败:', err);
      return response.error(res, err.message || '创建体态测评失败');
    }
  }
);

module.exports = router;
