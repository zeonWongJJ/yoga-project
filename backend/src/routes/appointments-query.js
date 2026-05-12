const express = require('express');
const router = express.Router();
const db = require('../db');

// 会员预约记录查询
router.get('/member', async (req, res) => {
  try {
    const { phone, status, start_date, end_date } = req.query;
    
    let sql = `
      SELECT 
        b.id, b.member_phone, b.status, b.created_at as booking_time,
        m.name as member_name, m.phone as member_phone,
        c.name as course_name,
        s.teacher_id, st.name as teacher_name,
        s.date, s.start_time, s.end_time,
        CONCAT(s.date, ' ', s.start_time) as class_time
      FROM booking b
      LEFT JOIN member m ON b.member_phone = m.phone
      LEFT JOIN schedule s ON b.schedule_id = s.id
      LEFT JOIN course c ON s.course_id = c.id
      LEFT JOIN staff st ON s.teacher_id = st.id
      WHERE 1=1
    `;
    
    const params = [];
    if (phone) {
      sql += ' AND m.phone LIKE ?';
      params.push(`%${phone}%`);
    }
    if (status) {
      sql += ' AND b.status = ?';
      params.push(status === 'pending' ? 'booked' : status === 'completed' ? 'checked_in' : status);
    }
    if (start_date) {
      sql += ' AND s.date >= ?';
      params.push(start_date);
    }
    if (end_date) {
      sql += ' AND s.date <= ?';
      params.push(end_date);
    }
    
    sql += ' ORDER BY b.created_at DESC';
    
    const [rows] = await db.query(sql, params);
    res.json({ success: true, data: rows });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
});

// 老师预约情况查询
router.get('/teacher', async (req, res) => {
  try {
    const { name, start_date, end_date } = req.query;
    
    let sql = `
      SELECT 
        s.id, s.date, s.start_time, s.end_time,
        CONCAT(s.date, ' ', s.start_time) as class_time,
        st.name as teacher_name,
        c.name as course_name,
        s.max_capacity,
        COUNT(b.id) as booking_count,
        SUM(CASE WHEN b.status = 'completed' THEN 1 ELSE 0 END) as checkin_count,
        IFNULL(ROUND(SUM(CASE WHEN b.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(b.id), 0), 1), 0) as attendance_rate
      FROM schedule s
      JOIN staff st ON s.teacher_id = st.id
      JOIN course c ON s.course_id = c.id
      LEFT JOIN booking b ON s.id = b.schedule_id
      WHERE 1=1
    `;
    
    const params = [];
    if (name) {
      sql += ' AND st.name LIKE ?';
      params.push(`%${name}%`);
    }
    if (start_date) {
      sql += ' AND s.date >= ?';
      params.push(start_date);
    }
    if (end_date) {
      sql += ' AND s.date <= ?';
      params.push(end_date);
    }
    
    sql += ' GROUP BY s.id ORDER BY s.date DESC, s.start_time';
    
    const [rows] = await db.query(sql, params);
    res.json({ success: true, data: rows });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
});

// 门店预约统计
router.get('/statistics', async (req, res) => {
  try {
    const { period, start_date, end_date } = req.query;
    
    // 总体统计
    const [totalStats] = await db.query(`
      SELECT 
        COUNT(*) as total_bookings,
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) as completed_bookings,
        SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) as cancelled_bookings,
        ROUND(SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) as avg_attendance_rate
      FROM booking
      WHERE 1=1
    `);
    
    // 热门课程
    const [hotCourses] = await db.query(`
      SELECT 
        c.name as course_name,
        COUNT(b.id) as booking_count,
        ROUND(SUM(CASE WHEN b.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(b.id), 1) as attendance_rate
      FROM booking b
      JOIN schedule s ON b.schedule_id = s.id
      JOIN course c ON s.course_id = c.id
      GROUP BY c.id
      ORDER BY booking_count DESC
      LIMIT 10
    `);
    
    // 预约趋势
    const [trendData] = await db.query(`
      SELECT 
        DATE(created_at) as date,
        COUNT(*) as count
      FROM booking
      WHERE created_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
      GROUP BY DATE(created_at)
      ORDER BY date
    `);
    
    // 课程分布
    const [courseDistribution] = await db.query(`
      SELECT 
        cc.name as name,
        COUNT(b.id) as value
      FROM booking b
      JOIN schedule s ON b.schedule_id = s.id
      JOIN course c ON s.course_id = c.id
      JOIN course_category cc ON c.category_id = cc.id
      GROUP BY cc.id
    `);
    
    res.json({
      success: true,
      data: {
        total_bookings: totalStats[0]?.total_bookings || 0,
        completed_bookings: totalStats[0]?.completed_bookings || 0,
        cancelled_bookings: totalStats[0]?.cancelled_bookings || 0,
        avg_attendance_rate: totalStats[0]?.avg_attendance_rate || 0,
        hot_courses: hotCourses,
        trend_data: trendData,
        course_distribution: (courseDistribution || []).map(d => ({ name: d.name, value: d.value }))
      }
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
});

// 导出Excel
router.get('/export', async (req, res) => {
  try {
    const { start_date, end_date } = req.query;
    
    let sql = `
      SELECT 
        b.id as '预约ID',
        m.name as '会员姓名',
        m.phone as '手机号',
        c.name as '课程名称',
        st.name as '老师',
        s.date as '上课日期',
        s.start_time as '开始时间',
        s.end_time as '结束时间',
        b.status as '状态',
        b.created_at as '预约时间'
      FROM booking b
      JOIN member m ON b.member_id = m.id
      JOIN schedule s ON b.schedule_id = s.id
      JOIN course c ON s.course_id = c.id
      JOIN staff st ON s.teacher_id = st.id
      WHERE 1=1
    `;
    
    const params = [];
    if (start_date) {
      sql += ' AND s.date >= ?';
      params.push(start_date);
    }
    if (end_date) {
      sql += ' AND s.date <= ?';
      params.push(end_date);
    }
    
    sql += ' ORDER BY b.created_at DESC';
    
    const [rows] = await db.query(sql, params);
    
    // 简化导出：返回CSV格式
    if (rows.length === 0) {
      return res.json({ success: true, message: '无数据可导出' });
    }
    
    const headers = Object.keys(rows[0]);
    let csv = headers.join(',') + '\n';
    rows.forEach(row => {
      csv += headers.map(h => row[h] || '').join(',') + '\n';
    });
    
    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader('Content-Disposition', 'attachment; filename=预约统计.csv');
    res.send('\ufeff' + csv); // UTF-8 BOM for Excel
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
});

module.exports = router;