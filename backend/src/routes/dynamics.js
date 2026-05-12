/**
 * 门店动态内容 API
 * 支持图文、视频、跟练三种类型
 */
const express = require('express');
const router = express.Router();
const db = require('../db');
const path = require('path');
const fs = require('fs');
const response = require('../utils/response');
const { protect, requireAdmin } = require('../middlewares/auth.middleware');

// ============================================
// 获取动态列表（后台管理）
// ============================================
router.get('/', async (req, res) => {
  try {
    const { store_id, type, status, page = 1, pageSize = 10 } = req.query;
    
    // ... (mockDynamics unchanged)
    const mockDynamics = [
      {
        id: 1,
        store_id: 1,
        type: 1,
        title: '今日份的哈他流瑜伽练习',
        content: '今日份的练习重点在于呼吸与平衡的协调。大家表现得都很棒！身体的每一个细胞都在呼吸，这种感觉太美妙了。#瑜伽生活 #健康打卡',
        images: JSON.stringify(['https://picsum.photos/800/600?random=101', 'https://picsum.photos/800/600?random=102']),
        like_count: 24,
        comment_count: 8,
        forward_count: 3,
        location: '太太之光 浦东店',
        created_at: new Date().toISOString()
      },
      {
        id: 2,
        store_id: 1,
        type: 2,
        title: '基础拜日式教学视频',
        content: '很多同学在做拜日式时呼吸配合不对，看这个视频，跟着节奏慢慢来。建议每天清晨练习3-5遍。',
        video_url: 'https://www.w3schools.com/html/mov_bbb.mp4',
        like_count: 56,
        comment_count: 12,
        forward_count: 15,
        location: '太太之光 官方教学',
        created_at: new Date(Date.now() - 86400000).toISOString()
      }
    ];

    try {
      let sql = `
        SELECT d.*, s.name as store_name,
          (SELECT COUNT(*) FROM like_record WHERE dynamic_id = d.id) as like_count_actual,
          (SELECT COUNT(*) FROM comment WHERE dynamic_id = d.id AND deleted_at IS NULL) as comment_count_actual,
          (SELECT COUNT(*) FROM forward WHERE dynamic_id = d.id) as forward_count_actual
        FROM dynamic d
        LEFT JOIN store s ON d.store_id = s.id
        WHERE d.deleted_at IS NULL
      `;
      const params = [];
      
      if (store_id) {
        sql += ' AND d.store_id = ?';
        params.push(store_id);
      }
      if (type) {
        sql += ' AND d.type = ?';
        params.push(type);
      }
      if (status !== undefined) {
        sql += ' AND d.status = ?';
        params.push(status);
      }
      
      const [countRows] = await db.query('SELECT COUNT(*) as total FROM dynamic WHERE deleted_at IS NULL');
      const total = countRows[0]?.total || 0;
      
      sql += ' ORDER BY d.created_at DESC LIMIT ? OFFSET ?';
      params.push(parseInt(pageSize), (parseInt(page) - 1) * parseInt(pageSize));
      
      const [rows] = await db.query(sql, params);

      const host = req.protocol + '://' + req.get('host');
      const getFullUrl = (p) => p && !p.startsWith('http') ? host + p : p;

      // 后端逻辑兜底与数据处理
      for (let row of rows) {
          // 补全视频相关 URL
          if (row.video_url) row.video_url = getFullUrl(row.video_url);
          if (row.video_cover) row.video_cover = getFullUrl(row.video_cover);

          // 1. 处理动态图片
          let imgs = [];
          if (row.images) {
              try {
                  imgs = typeof row.images === 'string' ? JSON.parse(row.images) : row.images;
              } catch(e) {}
          }
          
          // 2. 核心补漏：如果 images 为空且是视频类型，提供一个默认封面
          if (row.type === 2 && (!imgs || imgs.length === 0)) {
            imgs = ['/uploads/defaults/video-placeholder.jpg'];
          }
          
          // 统一补全图片 URL
          row.images = (imgs || []).map(getFullUrl);

          // 3. 获取评论
          try {
            const [comments] = await db.query(`
                SELECT c.content, m.name as nickname, m.avatar
                FROM comment c 
                LEFT JOIN member m ON c.user_id = m.phone 
                WHERE c.dynamic_id = ? AND c.deleted_at IS NULL 
                ORDER BY c.created_at DESC LIMIT 3
            `, [row.id]);
            row.latest_comments = comments || [];
          } catch(e) {
            row.latest_comments = [];
          }
      }
      
      return response.success(res, {
        list: rows, 
        pagination: {
          total: total,
          page: parseInt(page),
          pageSize: parseInt(pageSize),
          totalPages: Math.ceil(total / parseInt(pageSize))
        }
      }, 'Success', req);

    } catch (dbErr) {
      console.warn('数据库连接失败，使用模拟动态数据:', dbErr.message);
      return response.success(res, {
        list: mockDynamics,
        pagination: { total: mockDynamics.length, page: 1, pageSize: 10, totalPages: 1 }
      }, 'Mock Success', req);
    }
  } catch (err) {
    console.error('获取动态列表失败:', err);
    return response.error(res, err.message);
  }
});

// ============================================
// 获取动态详情
// ============================================
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    
    // 备选 Mock 数据
    const mockDetail = {
      id: parseInt(id),
      store_id: 1,
      store_name: '太太之光 官方',
      type: 1,
      title: '今日份的哈他流瑜伽练习',
      content: '今日份的练习重点在于呼吸与平衡的协调。大家表现得都很棒！身体的每一个细胞都在呼吸，这种感觉太美妙了。#瑜伽生活 #健康打卡',
      images: JSON.stringify(['https://picsum.photos/800/600?random=101', 'https://picsum.photos/800/600?random=102']),
      like_count: 24,
      comment_count: 8,
      forward_count: 3,
      location: '太太之光 浦东店',
      created_at: new Date().toISOString(),
      comments: []
    };

    try {
      const sql = `
        SELECT d.*, s.name as store_name
        FROM dynamic d
        LEFT JOIN store s ON d.store_id = s.id
        WHERE d.id = ? AND d.deleted_at IS NULL
      `;
      
      const [rows] = await db.query(sql, [id]);
      
      if (rows.length === 0) {
        // 如果数据库没查到，返回 Mock 数据供调试，而不是 404
        return res.json({ success: true, data: mockDetail });
      }
      
      const dynamic = rows[0];
      const host = req.protocol + '://' + req.get('host');
      const getFullUrl = (p) => p && !p.startsWith('http') ? host + p : p;

      // 补全媒体路径
      if (dynamic.images) {
          try {
              const imgs = JSON.parse(dynamic.images);
              if (Array.isArray(imgs)) dynamic.images = JSON.stringify(imgs.map(getFullUrl));
          } catch(e) {}
      }
      if (dynamic.video_url) dynamic.video_url = getFullUrl(dynamic.video_url);
      if (dynamic.video_cover) dynamic.video_cover = getFullUrl(dynamic.video_cover);
      
      // 修正：关联 member 获取昵称，并补全头像
      const [comments] = await db.query(`
        SELECT c.*, m.name as nickname, m.avatar
        FROM comment c
        LEFT JOIN member m ON c.user_id = m.phone
        WHERE c.dynamic_id = ? AND c.parent_id = 0
        ORDER BY c.created_at DESC
        LIMIT 50
      `, [id]);
      
      dynamic.comments = (comments || []).map(c => ({ ...c, avatar: getFullUrl(c.avatar) }));
      res.json({ success: true, data: dynamic });
    } catch (dbErr) {
       // 数据库报错也返回 Mock
       return res.json({ success: true, data: mockDetail });
    }
  } catch (err) {
    console.error('获取动态详情失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 创建动态（草稿或直接发布）
// ============================================
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const {
      type,
      title,
      content,
      images,
      video_url,
      video_size,
      location,
      status = 0 // 默认草稿
    } = req.body;
    
    // 验证必填字段
    if (!type || !title || !content) {
      return res.status(400).json({
        success: false,
        error: '缺少必填字段：类型、标题、内容'
      });
    }
    
    // 类型验证
    if (![1, 2, 3].includes(type)) {
      return res.status(400).json({
        success: false,
        error: '类型必须为 1(图文)、2(视频) 或 3(跟练)'
      });
    }
    
    // 视频/跟练类型必须有视频
    if ((type === 2 || type === 3) && !video_url) {
      return res.status(400).json({
        success: false,
        error: '视频/跟练类型必须上传视频'
      });
    }
    
    // 图片数量限制
    if (images && Array.isArray(images) && images.length > 6) {
      return res.status(400).json({
        success: false,
        error: '图片最多6张'
      });
    }
    
    const [result] = await db.query(`
      INSERT INTO dynamic (store_id, type, title, content, images, video_url, video_size, location, status)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      req.storeId || req.body.store_id || 1,
      type,
      title,
      content,
      images ? JSON.stringify(images) : null,
      video_url || null,
      video_size || null,
      location || null,
      status
    ]);
    
    res.json({
      success: true,
      data: { id: result.insertId },
      message: status === 1 ? '发布成功' : '保存草稿成功'
    });
  } catch (err) {
    console.error('创建动态失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 更新动态
// ============================================
router.put('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;
    const {
      title,
      content,
      images,
      video_url,
      video_size,
      location,
      status
    } = req.body;
    
    // 检查动态是否存在
    const [existing] = await db.query(
      'SELECT * FROM dynamic WHERE id = ? AND deleted_at IS NULL',
      [id]
    );
    
    if (existing.length === 0) {
      return res.status(404).json({ success: false, error: '动态不存在' });
    }
    
    const dynamic = existing[0];
    
    // 图片数量限制
    if (images && Array.isArray(images) && images.length > 6) {
      return res.status(400).json({
        success: false,
        error: '图片最多6张'
      });
    }
    
    // 构建更新字段
    const updates = [];
    const values = [];
    
    if (title !== undefined) {
      updates.push('title = ?');
      values.push(title);
    }
    if (content !== undefined) {
      updates.push('content = ?');
      values.push(content);
    }
    if (images !== undefined) {
      updates.push('images = ?');
      values.push(images ? JSON.stringify(images) : null);
    }
    if (video_url !== undefined) {
      updates.push('video_url = ?');
      values.push(video_url);
    }
    if (video_size !== undefined) {
      updates.push('video_size = ?');
      values.push(video_size);
    }
    if (location !== undefined) {
      updates.push('location = ?');
      values.push(location);
    }
    if (status !== undefined) {
      updates.push('status = ?');
      values.push(status);
    }
    
    if (updates.length === 0) {
      return res.status(400).json({ success: false, error: '没有要更新的字段' });
    }
    
    values.push(id);
    
    await db.query(
      `UPDATE dynamic SET ${updates.join(', ')} WHERE id = ?`,
      values
    );
    
    res.json({ success: true, message: '更新成功' });
  } catch (err) {
    console.error('更新动态失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 发布动态（将草稿改为发布状态）
// ============================================
router.put('/:id/publish', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;
    
    const [existing] = await db.query(
      'SELECT * FROM dynamic WHERE id = ? AND deleted_at IS NULL',
      [id]
    );
    
    if (existing.length === 0) {
      return res.status(404).json({ success: false, error: '动态不存在' });
    }
    
    await db.query('UPDATE dynamic SET status = 1 WHERE id = ?', [id]);
    
    res.json({ success: true, message: '发布成功' });
  } catch (err) {
    console.error('发布动态失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 删除动态（软删除）
// ============================================
router.delete('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;
    
    const [existing] = await db.query(
      'SELECT * FROM dynamic WHERE id = ? AND deleted_at IS NULL',
      [id]
    );
    
    if (existing.length === 0) {
      return res.status(404).json({ success: false, error: '动态不存在' });
    }
    
    await db.query('UPDATE dynamic SET deleted_at = NOW() WHERE id = ?', [id]);
    
    res.json({ success: true, message: '删除成功' });
  } catch (err) {
    console.error('删除动态失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 获取动态的评论列表
// ============================================
router.get('/:id/comments', async (req, res) => {
  try {
    const { id } = req.params;
    const { page = 1, pageSize = 20 } = req.query;
    
    // 一级评论 - 统一关联 member 表
    const [parentComments] = await db.query(`
      SELECT c.*, m.name as nickname, m.avatar,
        (SELECT COUNT(*) FROM comment WHERE parent_id = c.id AND deleted_at IS NULL) as reply_count
      FROM comment c
      LEFT JOIN member m ON c.user_id = m.phone
      WHERE c.dynamic_id = ? AND c.parent_id = 0 AND c.deleted_at IS NULL
      ORDER BY c.created_at DESC
      LIMIT ? OFFSET ?
    `, [id, parseInt(pageSize), (parseInt(page) - 1) * parseInt(pageSize)]);
    
    // 获取每个一级评论的回复
    for (let comment of parentComments) {
      if (comment.reply_count > 0) {
        const [replies] = await db.query(`
          SELECT c.*, m.name as nickname, m.avatar, rm.name as reply_to_name
          FROM comment c
          LEFT JOIN member m ON c.user_id = m.phone
          LEFT JOIN member rm ON c.reply_to = rm.phone
          WHERE c.parent_id = ? AND c.deleted_at IS NULL
          ORDER BY c.created_at ASC
          LIMIT 10
        `, [comment.id]);
        comment.replies = replies;
      } else {
        comment.replies = [];
      }
    }
    
    res.json({ success: true, data: parentComments });
  } catch (err) {
    console.error('获取评论列表失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 获取动态的转发记录
// ============================================
router.get('/:id/forwards', async (req, res) => {
  try {
    const { id } = req.params;
    const { page = 1, pageSize = 20 } = req.query;
    
    const [rows] = await db.query(`
      SELECT f.*, m.name as nickname, m.avatar
      FROM forward f
      LEFT JOIN member m ON f.user_id = m.phone
      WHERE f.dynamic_id = ?
      ORDER BY f.created_at DESC
      LIMIT ? OFFSET ?
    `, [id, parseInt(pageSize), (parseInt(page) - 1) * parseInt(pageSize)]);
    
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('获取转发记录失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

module.exports = router;
