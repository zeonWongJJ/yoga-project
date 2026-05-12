const express = require('express');
const router = express.Router();
const db = require('../db');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const response = require('../utils/response');
const { protect } = require('../middlewares/auth.middleware');

function requireAdmin(req, res, next) {
  if (req.user?.type !== 'admin') return response.error(res, '仅管理员可操作', 403);
  next();
}

// 配置文件上传
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const uploadDir = path.join(__dirname, '../../uploads/avatars');
    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir, { recursive: true });
    }
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    const ext = path.extname(file.originalname);
    cb(null, 'staff-' + uniqueSuffix + ext);
  }
});

const upload = multer({
  storage,
  limits: { fileSize: 2 * 1024 * 1024 }, // 2MB
  fileFilter: (req, file, cb) => {
    const allowedTypes = /jpeg|jpg|png|gif|webp/;
    const ext = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mime = allowedTypes.test(file.mimetype);
    if (ext && mime) {
      cb(null, true);
    } else {
      cb(new Error('只支持图片文件 (jpg, png, gif, webp)')); 
    }
  }
});

// 默认头像生成（基于性别）
const DEFAULT_AVATARS = {
  male: '/uploads/avatars/default-male.svg',
  female: '/uploads/avatars/default-female.svg'
};

function getDefaultAvatar(gender) {
  return DEFAULT_AVATARS[gender] || DEFAULT_AVATARS.female;
}

// 手机号验证正则（中国大陆11位手机号）
const phoneRegex = /^1[3-9]\d{9}$/;

// 有效角色列表
const VALID_ROLES = ['manager', 'teacher', 'receptionist', 'parttime', 'sales'];

// 有效教学类型列表
const VALID_TEACHER_TYPES = ['group', 'private'];

/**
 * 验证员工数据
 */
function validateStaffData(data, isUpdate = false) {
  const errors = [];

  // 姓名（必填）
  if (!isUpdate || data.name !== undefined) {
    if (!data.name || typeof data.name !== 'string' || data.name.trim() === '') {
      errors.push('姓名不能为空');
    }
  }

  // 手机号（必填，格式验证）
  if (!isUpdate || data.phone !== undefined) {
    if (!data.phone) {
      errors.push('手机号不能为空');
    } else if (!phoneRegex.test(data.phone)) {
      errors.push('手机号格式不正确，请输入11位有效手机号');
    }
  }

  // 性别
  if (data.gender !== undefined && data.gender !== null) {
    if (!['male', 'female'].includes(data.gender)) {
      errors.push('性别只能是 male 或 female');
    }
  }

  // 角色验证
  if (data.roles !== undefined) {
    if (!Array.isArray(data.roles)) {
      errors.push('角色必须是数组格式');
    } else {
      const invalidRoles = data.roles.filter(r => !VALID_ROLES.includes(r));
      if (invalidRoles.length > 0) {
        errors.push(`无效的角色: ${invalidRoles.join(', ')}`);
      }
    }
  }

  // 教学类型验证（仅当是老师时）
  if (data.teacher_types !== undefined && data.teacher_types !== null) {
    if (!Array.isArray(data.teacher_types)) {
      errors.push('教学类型必须是数组格式');
    } else {
      const invalidTypes = data.teacher_types.filter(t => !VALID_TEACHER_TYPES.includes(t));
      if (invalidTypes.length > 0) {
        errors.push(`无效的教学类型: ${invalidTypes.join(', ')}`);
      }
    }
  }

  // 教学年限验证
  if (data.teaching_years !== undefined && data.teaching_years !== null) {
    const years = parseInt(data.teaching_years);
    if (isNaN(years) || years < 0 || years > 50) {
      errors.push('教学年限必须是0-50之间的整数');
    }
  }

  return errors;
}

/**
 * 处理员工数据（设置 is_teacher 标识）
 */
function processStaffData(data) {
  const processed = { ...data };

  // 判断是否为老师角色
  if (processed.roles && Array.isArray(processed.roles)) {
    processed.is_teacher = processed.roles.includes('teacher');
  }

  // 如果不是老师，清空老师相关字段
  if (!processed.is_teacher) {
    processed.teacher_types = null;
    processed.teaching_years = null;
    processed.expertise = null;
    processed.bio = null;
  }

  return processed;
}

// GET /api/staff - 获取员工列表
router.get('/', async (req, res) => {
  try {
    const { store_id, role, is_teacher } = req.query;
    
    let sql = 'SELECT * FROM staff WHERE 1=1';
    const params = [];

    if (is_teacher !== undefined) {
      sql = `
        SELECT st.*, 
               IFNULL(AVG(r.score), 5.0) as reiki_score,
               COUNT(r.id) as rating_count
        FROM staff st
        LEFT JOIN teacher_rating r ON st.id = r.teacher_id
        WHERE 1=1
      `;
      if (store_id) {
        sql += ' AND st.store_id = ?';
        params.push(store_id);
      }
      // 🌟 修正：兼容 1, '1', 'true' 等多种真值形式
      const isTeacherTrue = is_teacher === 'true' || is_teacher === '1' || is_teacher === 1;
      sql += ' AND st.is_teacher = ?';
      params.push(isTeacherTrue ? 1 : 0);
      sql += ' AND st.status = 1 GROUP BY st.id ORDER BY reiki_score DESC';
    }
 else {
      // 默认在移动端首页等场景只看老师，且带评分
      sql = `
        SELECT st.*, 
               IFNULL(AVG(r.score), 5.0) as reiki_score,
               COUNT(r.id) as rating_count
        FROM staff st
        LEFT JOIN teacher_rating r ON st.id = r.teacher_id
        WHERE st.is_teacher = 1 AND st.status = 1
        GROUP BY st.id
        ORDER BY reiki_score DESC
      `;
    }

    const [rows] = await db.query(sql, params);

    return response.success(res, rows, 'Success', req);
    } catch (err) {
    console.error('获取员工列表失败:', err);
    return response.error(res, err.message);
    }
    });

// GET /api/staff/teachers/list - 获取所有老师列表（用于排课选择）
router.get('/teachers/list', async (req, res) => {
  try {
    const { store_id } = req.query;

    let sql = 'SELECT id, name, phone, teacher_types, teaching_years, expertise FROM staff WHERE is_teacher = 1 AND status = 1';
    const params = [];

    if (store_id) {
      sql += ' AND store_id = ?';
      params.push(store_id);
    }

    sql += ' ORDER BY name';

    const [rows] = await db.query(sql, params);
    res.json({
      success: true,
      data: rows,
      total: rows.length
    });
  } catch (err) {
    console.error('获取老师列表失败:', err);
    res.status(500).json({
      success: false,
      error: err.message
    });
  }
});

// GET /api/staff/:id - 获取单个员工详情
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;

    const [rows] = await db.query('SELECT * FROM staff WHERE id = ?', [id]);

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: '员工不存在'
      });
    }

    res.json({
      success: true,
      data: rows[0]
    });
  } catch (err) {
    console.error('获取员工详情失败:', err);
    res.status(500).json({
      success: false,
      error: err.message
    });
  }
});

// POST /api/staff - 创建员工
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const { store_id, name, avatar, phone, gender, roles, teacher_types, teaching_years, expertise, bio } = req.body;

    // 数据验证
    const errors = validateStaffData(req.body);
    if (errors.length > 0) {
      return res.status(400).json({ 
        success: false, 
        errors 
      });
    }

    // 处理数据
    const processedData = processStaffData(req.body);

    // 检查手机号是否已存在
    const [existing] = await db.query('SELECT id FROM staff WHERE phone = ?', [phone]);
    if (existing.length > 0) {
      return res.status(400).json({ 
        success: false, 
        error: '该手机号已存在' 
      });
    }

    // 如果没有上传头像，使用默认头像
    const finalAvatar = avatar || getDefaultAvatar(gender);

    // 插入数据
    const sql = `
      INSERT INTO staff (
        store_id, name, avatar, phone, gender, roles, is_teacher, 
        teacher_types, teaching_years, expertise, bio, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)
    `;

    const [result] = await db.query(sql, [
      store_id || 1,
      name.trim(),
      finalAvatar,
      phone,
      gender || 'female',
      JSON.stringify(processedData.roles || ['teacher']),
      processedData.is_teacher ? 1 : 0,
      processedData.teacher_types ? JSON.stringify(processedData.teacher_types) : null,
      processedData.teaching_years || null,
      processedData.expertise || null,
      processedData.bio || null
    ]);

    res.status(201).json({
      success: true,
      message: '员工创建成功',
      data: {
        id: result.insertId,
        avatar: finalAvatar,
        ...processedData
      }
    });
  } catch (err) {
    console.error('创建员工失败:', err);
    res.status(500).json({ 
      success: false, 
      error: err.message 
    });
  }
});

// PUT /api/staff/:id - 更新员工信息
router.put('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;
    const { name, avatar, phone, gender, roles, teacher_types, teaching_years, expertise, bio, status } = req.body;

    // 检查员工是否存在
    const [existing] = await db.query('SELECT * FROM staff WHERE id = ?', [id]);
    if (existing.length === 0) {
      return res.status(404).json({ 
        success: false, 
        error: '员工不存在' 
      });
    }

    // 数据验证
    const errors = validateStaffData(req.body, true);
    if (errors.length > 0) {
      return res.status(400).json({ 
        success: false, 
        errors 
      });
    }

    // 处理数据
    const processedData = processStaffData(req.body);

    // 如果修改了手机号，检查是否与其他员工冲突
    if (phone && phone !== existing[0].phone) {
      const [phoneCheck] = await db.query('SELECT id FROM staff WHERE phone = ? AND id != ?', [phone, id]);
      if (phoneCheck.length > 0) {
        return res.status(400).json({ 
          success: false, 
          error: '该手机号已被其他员工使用' 
        });
      }
    }

    // 构建更新SQL
    const updateFields = [];
    const updateValues = [];

    if (name !== undefined) {
      updateFields.push('name = ?');
      updateValues.push(name.trim());
    }
    if (avatar !== undefined) {
      updateFields.push('avatar = ?');
      updateValues.push(avatar);
    }
    if (phone !== undefined) {
      updateFields.push('phone = ?');
      updateValues.push(phone);
    }
    if (gender !== undefined) {
      updateFields.push('gender = ?');
      updateValues.push(gender);
    }
    if (roles !== undefined) {
      updateFields.push('roles = ?');
      updateValues.push(JSON.stringify(roles));
      updateFields.push('is_teacher = ?');
      updateValues.push(roles.includes('teacher') ? 1 : 0);
    }
    if (teacher_types !== undefined) {
      updateFields.push('teacher_types = ?');
      updateValues.push(teacher_types ? JSON.stringify(teacher_types) : null);
    }
    if (teaching_years !== undefined) {
      updateFields.push('teaching_years = ?');
      updateValues.push(teaching_years);
    }
    if (expertise !== undefined) {
      updateFields.push('expertise = ?');
      updateValues.push(expertise);
    }
    if (bio !== undefined) {
      updateFields.push('bio = ?');
      updateValues.push(bio);
    }
    if (status !== undefined) {
      updateFields.push('status = ?');
      updateValues.push(status);
    }

    if (updateFields.length === 0) {
      return res.status(400).json({ 
        success: false, 
        error: '没有需要更新的字段' 
      });
    }

    updateValues.push(id);

    await db.query(`UPDATE staff SET ${updateFields.join(', ')} WHERE id = ?`, updateValues);

    res.json({
      success: true,
      message: '员工信息更新成功'
    });
  } catch (err) {
    console.error('更新员工信息失败:', err);
    res.status(500).json({ 
      success: false, 
      error: err.message 
    });
  }
});

// DELETE /api/staff/:id - 删除员工
router.delete('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;

    // 检查员工是否存在
    const [existing] = await db.query('SELECT * FROM staff WHERE id = ?', [id]);
    if (existing.length === 0) {
      return res.status(404).json({ 
        success: false, 
        error: '员工不存在' 
      });
    }

    // 检查是否有排课关联（如果有排课记录则不能删除）
    const [schedules] = await db.query('SELECT id FROM schedule WHERE teacher_id = ? LIMIT 1', [id]);
    if (schedules.length > 0) {
      return res.status(400).json({ 
        success: false, 
        error: '该老师有排课记录，无法删除' 
      });
    }

    await db.query('DELETE FROM staff WHERE id = ?', [id]);

    res.json({
      success: true,
      message: '员工删除成功'
    });
  } catch (err) {
    console.error('删除员工失败:', err);
    res.status(500).json({ 
      success: false, 
      error: err.message 
    });
  }
});

// POST /api/staff/upload-avatar - 上传员工头像
router.post('/upload-avatar', protect, requireAdmin, upload.single('avatar'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        error: '请选择要上传的图片'
      });
    }

    const avatarUrl = `/uploads/avatars/${req.file.filename}`;
    
    res.json({
      success: true,
      data: { avatar: avatarUrl },
      message: '头像上传成功'
    });
  } catch (err) {
    console.error('上传头像失败:', err);
    res.status(500).json({
      success: false,
      error: err.message
    });
  }
});

module.exports = router;
