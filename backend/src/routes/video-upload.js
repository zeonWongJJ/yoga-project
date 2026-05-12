/**
 * 视频分片上传 API
 * 支持大视频文件的断点续传
 */
const express = require('express');
const router = express.Router();
const db = require('../db');
const path = require('path');
const fs = require('fs');
const crypto = require('crypto');

// 上传目录
const UPLOAD_DIR = path.join(__dirname, '../../uploads/videos');
const CHUNK_DIR = path.join(UPLOAD_DIR, 'chunks');
const FINAL_DIR = path.join(UPLOAD_DIR, 'final');

// 确保目录存在
if (!fs.existsSync(CHUNK_DIR)) fs.mkdirSync(CHUNK_DIR, { recursive: true });
if (!fs.existsSync(FINAL_DIR)) fs.mkdirSync(FINAL_DIR, { recursive: true });

// 文件大小限制: 1GB
const MAX_FILE_SIZE = 1024 * 1024 * 1024;

// ============================================
// 初始化上传（获取 upload_id）
// ============================================
router.post('/init', async (req, res) => {
  try {
    const { file_name, file_size, chunk_total } = req.body;
    
    if (!file_name || !file_size || !chunk_total) {
      return res.status(400).json({
        success: false,
        error: '缺少必填字段：文件名、文件大小、分片总数'
      });
    }
    
    // 检查文件大小
    if (file_size > MAX_FILE_SIZE) {
      return res.status(400).json({
        success: false,
        error: '文件大小超过限制(最大1GB)'
      });
    }
    
    // 生成唯一 upload_id
    const upload_id = crypto.randomBytes(16).toString('hex');
    
    // 创建上传记录
    await db.query(`
      INSERT INTO video_chunk (upload_id, file_name, file_size, chunk_index, chunk_total, status)
      VALUES (?, ?, ?, 0, ?, 0)
    `, [upload_id, file_name, file_size, chunk_total]);
    
    // 创建分片存储目录
    const chunkPath = path.join(CHUNK_DIR, upload_id);
    if (!fs.existsSync(chunkPath)) fs.mkdirSync(chunkPath, { recursive: true });
    
    res.json({
      success: true,
      data: {
        upload_id,
        chunk_size: Math.ceil(file_size / chunk_total)
      },
      message: '上传初始化成功'
    });
  } catch (err) {
    console.error('初始化上传失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 上传分片
// ============================================
router.post('/chunk', async (req, res) => {
  try {
    const { upload_id, chunk_index, chunk_hash } = req.body;
    const chunkData = req.file; // 使用 multer 处理
    
    if (!upload_id || !chunk_index || !chunkData) {
      return res.status(400).json({
        success: false,
        error: '缺少必填字段：upload_id、分片索引、分片数据'
      });
    }
    
    // 检查上传记录
    const [records] = await db.query(
      'SELECT * FROM video_chunk WHERE upload_id = ?',
      [upload_id]
    );
    
    if (records.length === 0) {
      return res.status(404).json({ success: false, error: '上传记录不存在' });
    }
    
    const record = records[0];
    
    // 保存分片
    const chunkPath = path.join(CHUNK_DIR, upload_id);
    const chunkFile = path.join(chunkPath, `${chunk_index}.chunk`);
    
    // 如果是 multer 处理的文件，移动临时文件
    if (chunkData && chunkData.path) {
      fs.renameSync(chunkData.path, chunkFile);
    } else if (req.body.chunk_data) {
      // 如果是 base64 数据
      const buffer = Buffer.from(req.body.chunk_data, 'base64');
      fs.writeFileSync(chunkFile, buffer);
    }
    
    // 记录分片信息
    await db.query(`
      INSERT INTO video_chunk (upload_id, file_name, file_size, chunk_index, chunk_total, chunk_hash, status)
      VALUES (?, ?, ?, ?, ?, ?, 0)
      ON DUPLICATE KEY UPDATE chunk_hash = ?, status = 0
    `, [
      upload_id, record.file_name, record.file_size, chunk_index, record.chunk_total,
      chunk_hash || null, chunk_hash || null
    ]);
    
    // 检查已上传分片数量
    const [uploadedChunks] = await db.query(
      'SELECT COUNT(*) as count FROM video_chunk WHERE upload_id = ? AND chunk_index > 0',
      [upload_id]
    );
    
    const uploadedCount = uploadedChunks[0].count;
    const progress = Math.round((uploadedCount / record.chunk_total) * 100);
    
    res.json({
      success: true,
      data: {
        chunk_index,
        uploaded_count: uploadedCount,
        total_chunks: record.chunk_total,
        progress
      },
      message: '分片上传成功'
    });
  } catch (err) {
    console.error('上传分片失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 检查上传进度（断点续传）
// ============================================
router.get('/progress/:upload_id', async (req, res) => {
  try {
    const { upload_id } = req.params;
    
    const [records] = await db.query(
      'SELECT * FROM video_chunk WHERE upload_id = ?',
      [upload_id]
    );
    
    if (records.length === 0) {
      return res.status(404).json({ success: false, error: '上传记录不存在' });
    }
    
    const mainRecord = records.find(r => r.chunk_index === 0) || records[0];
    
    // 获取已上传的分片索引列表
    const [uploadedChunks] = await db.query(
      'SELECT chunk_index, chunk_hash FROM video_chunk WHERE upload_id = ? AND chunk_index > 0',
      [upload_id]
    );
    
    const uploadedIndexes = uploadedChunks.map(c => c.chunk_index);
    const progress = Math.round((uploadedIndexes.length / mainRecord.chunk_total) * 100);
    
    res.json({
      success: true,
      data: {
        upload_id,
        file_name: mainRecord.file_name,
        file_size: mainRecord.file_size,
        total_chunks: mainRecord.chunk_total,
        uploaded_indexes: uploadedIndexes,
        progress,
        status: mainRecord.status
      }
    });
  } catch (err) {
    console.error('检查上传进度失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 合并分片（完成上传）
// ============================================
router.post('/complete', async (req, res) => {
  try {
    const { upload_id } = req.body;
    
    if (!upload_id) {
      return res.status(400).json({
        success: false,
        error: '缺少必填字段：upload_id'
      });
    }
    
    const [records] = await db.query(
      'SELECT * FROM video_chunk WHERE upload_id = ?',
      [upload_id]
    );
    
    if (records.length === 0) {
      return res.status(404).json({ success: false, error: '上传记录不存在' });
    }
    
    const mainRecord = records.find(r => r.chunk_index === 0) || records[0];
    
    // 检查所有分片是否已上传
    const [uploadedChunks] = await db.query(
      'SELECT COUNT(*) as count FROM video_chunk WHERE upload_id = ? AND chunk_index > 0',
      [upload_id]
    );
    
    if (uploadedChunks[0].count < mainRecord.chunk_total) {
      return res.status(400).json({
        success: false,
        error: `分片不完整，已上传 ${uploadedChunks[0].count}/${mainRecord.chunk_total}`
      });
    }
    
    // 合并分片
    const chunkPath = path.join(CHUNK_DIR, upload_id);
    const finalFileName = `${upload_id}_${mainRecord.file_name}`;
    const finalPath = path.join(FINAL_DIR, finalFileName);
    
    const writeStream = fs.createWriteStream(finalPath);
    
    // 按顺序合并分片
    for (let i = 1; i <= mainRecord.chunk_total; i++) {
      const chunkFile = path.join(chunkPath, `${i}.chunk`);
      if (fs.existsSync(chunkFile)) {
        const chunkBuffer = fs.readFileSync(chunkFile);
        writeStream.write(chunkBuffer);
      }
    }
    
    writeStream.end();
    
    // 等待写入完成
    await new Promise(resolve => writeStream.on('finish', resolve));
    
    // 清理分片
    fs.rmSync(chunkPath, { recursive: true, force: true });
    
    // 更新上传状态
    await db.query(
      'UPDATE video_chunk SET status = 1 WHERE upload_id = ?',
      [upload_id]
    );
    
    // 生成访问URL
    const video_url = `/uploads/videos/final/${finalFileName}`;
    
    res.json({
      success: true,
      data: {
        video_url,
        file_name: mainRecord.file_name,
        file_size: mainRecord.file_size
      },
      message: '视频上传完成'
    });
  } catch (err) {
    console.error('合并分片失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 取消上传（清理分片）
// ============================================
router.delete('/cancel/:upload_id', async (req, res) => {
  try {
    const { upload_id } = req.params;
    
    // 清理分片目录
    const chunkPath = path.join(CHUNK_DIR, upload_id);
    if (fs.existsSync(chunkPath)) {
      fs.rmSync(chunkPath, { recursive: true, force: true });
    }
    
    // 删除数据库记录
    await db.query('DELETE FROM video_chunk WHERE upload_id = ?', [upload_id]);
    
    res.json({ success: true, message: '上传已取消' });
  } catch (err) {
    console.error('取消上传失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

module.exports = router;