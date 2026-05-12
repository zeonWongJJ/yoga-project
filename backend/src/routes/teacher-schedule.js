const express = require('express');
const router = express.Router({ mergeParams: true });
const db = require('../db');

// ============================================
// 老师作息管理 API
// ============================================

// 获取老师周作息
router.get('/weekly-schedule', async (req, res) => {
  try {
    const { teacherId } = req.params;
    
    // 验证是否为私教老师
    const [staff] = await db.query(
      `SELECT id, name, is_teacher, teacher_types FROM staff WHERE id = ?`,
      [teacherId]
    );
    
    if (staff.length === 0) {
      return res.status(404).json({ success: false, error: '老师不存在' });
    }
    
    // 获取周作息
    const [schedules] = await db.query(
      `SELECT * FROM teacher_weekly_schedule WHERE teacher_id = ? ORDER BY day_of_week, start_time`,
      [teacherId]
    );
    
    // 按天分组
    const weekSchedule = {};
    for (let i = 1; i <= 7; i++) {
      weekSchedule[i] = schedules.filter(s => s.day_of_week === i);
    }
    
    res.json({
      success: true,
      data: {
        teacher: staff[0],
        schedule: weekSchedule
      }
    });
  } catch (err) {
    console.error('获取老师周作息失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 更新老师周作息（覆盖式更新）
router.put('/weekly-schedule', async (req, res) => {
  try {
    const { teacherId } = req.params;
    const { schedule } = req.body;
    
    // schedule 格式: { 1: [{start_time, end_time, type}], 2: [...], ... }
    
    // 删除旧作息
    await db.query('DELETE FROM teacher_weekly_schedule WHERE teacher_id = ?', [teacherId]);
    
    // 插入新作息
    const values = [];
    for (let day = 1; day <= 7; day++) {
      const daySchedule = schedule[day] || [];
      for (const item of daySchedule) {
        values.push([teacherId, day, item.start_time, item.end_time, item.type || 'work']);
      }
    }
    
    if (values.length > 0) {
      await db.query(
        `INSERT INTO teacher_weekly_schedule (teacher_id, day_of_week, start_time, end_time, type) VALUES ?`,
        [values]
      );
    }
    
    res.json({ success: true, message: '周作息更新成功' });
  } catch (err) {
    console.error('更新老师周作息失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 获取老师休息日列表
router.get('/day-offs', async (req, res) => {
  try {
    const { teacherId } = req.params;
    const { start_date, end_date } = req.query;
    
    let sql = 'SELECT * FROM teacher_day_off WHERE teacher_id = ?';
    const params = [teacherId];
    
    if (start_date) {
      sql += ' AND date >= ?';
      params.push(start_date);
    }
    if (end_date) {
      sql += ' AND date <= ?';
      params.push(end_date);
    }
    
    sql += ' ORDER BY date, start_time';
    
    const [rows] = await db.query(sql, params);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('获取老师休息日失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 添加老师休息日
router.post('/day-offs', async (req, res) => {
  try {
    const { teacherId } = req.params;
    const { date, start_time, end_time, reason } = req.body;
    
    if (!date) {
      return res.status(400).json({ success: false, error: '日期不能为空' });
    }
    
    const [result] = await db.query(
      `INSERT INTO teacher_day_off (teacher_id, date, start_time, end_time, reason) VALUES (?, ?, ?, ?, ?)`,
      [teacherId, date, start_time || null, end_time || null, reason || null]
    );
    
    res.json({
      success: true,
      data: { id: result.insertId, date, start_time, end_time, reason },
      message: '休息日添加成功'
    });
  } catch (err) {
    console.error('添加老师休息日失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 删除老师休息日
router.delete('/day-offs/:dayOffId', async (req, res) => {
  try {
    const { teacherId, dayOffId } = req.params;
    
    await db.query(
      'DELETE FROM teacher_day_off WHERE id = ? AND teacher_id = ?',
      [dayOffId, teacherId]
    );
    
    res.json({ success: true, message: '休息日删除成功' });
  } catch (err) {
    console.error('删除老师休息日失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 获取老师某日可预约时间段
router.get('/available-slots', async (req, res) => {
  try {
    const { teacher_id, teacherId, date, course_id } = req.query;
    const finalTeacherId = teacher_id || teacherId;
    
    if (!finalTeacherId) {
      return res.status(400).json({ success: false, error: '老师ID不能为空' });
    }
    if (!date) {
      return res.status(400).json({ success: false, error: '日期不能为空' });
    }
    
    // 获取课程信息（用于获取预约时长限制）
    let course = null;
    if (course_id) {
      const [courses] = await db.query('SELECT * FROM course WHERE id = ?', [course_id]);
      course = courses[0];
    }
    
    const minDuration = course?.min_booking_duration || 30;
    const maxDuration = course?.max_booking_duration || 120;
    const advanceHours = course?.advance_booking_hours;
    
    // 获取星期几
    const dayOfWeek = new Date(date).getDay() || 7;
    
    // 获取当天的周作息
    const [weeklySchedule] = await db.query(
      `SELECT * FROM teacher_weekly_schedule WHERE teacher_id = ? AND day_of_week = ? ORDER BY start_time`,
      [finalTeacherId, dayOfWeek]
    );
    
    // 获取当天的特殊休息日
    const [dayOffs] = await db.query(
      `SELECT * FROM teacher_day_off WHERE teacher_id = ? AND date = ?`,
      [finalTeacherId, date]
    );
    
    // 获取当天已预约的时间段
    const [bookings] = await db.query(
      `SELECT start_time, end_time FROM booking WHERE teacher_id = ? AND date = ? AND status != 'cancelled'`,
      [finalTeacherId, date]
    );
    
    // 计算可用时间段
    const availableSlots = [];
    const workSlots = weeklySchedule.filter(s => s.type === 'work');
    const breakSlots = weeklySchedule.filter(s => s.type === 'break');
    
    for (const work of workSlots) {
      // 检查是否全天休息
      const isFullDayOff = dayOffs.some(d => d.start_time === null);
      if (isFullDayOff) continue;
      
      // 生成时间段（每30分钟一个slot）
      let currentTime = work.start_time;
      const endTime = work.end_time;
      
      while (currentTime < endTime) {
        const slotStart = currentTime;
        const slotEnd = addMinutes(currentTime, 30);
        
        if (slotEnd > endTime) break;
        
        // 检查是否在休息时间内
        const isInBreak = breakSlots.some(b => 
          slotStart >= b.start_time && slotEnd <= b.end_time
        );
        
        // 检查是否在特殊休息时间内
        const isInDayOff = dayOffs.some(d => 
          d.start_time && slotStart >= d.start_time && slotEnd <= (d.end_time || '23:59:59')
        );
        
        // 检查是否已被预约
        const isBooked = bookings.some(b => 
          timeRangesOverlap(slotStart, slotEnd, b.start_time, b.end_time)
        );
        
        // 检查是否已经过去
        const slotDateTime = new Date(`${date} ${slotStart}`);
        const now = new Date();
        const isPast = slotDateTime <= now;
        
        // 检查是否在提前预约时间范围内
        const isTooSoon = advanceHours && 
          (slotDateTime - now) < advanceHours * 60 * 60 * 1000;
        
        if (!isInBreak && !isInDayOff && !isBooked && !isPast && !isTooSoon) {
          availableSlots.push({
            start_time: slotStart,
            end_time: slotEnd,
            available: true
          });
        } else {
          availableSlots.push({
            start_time: slotStart,
            end_time: slotEnd,
            available: false,
            reason: isPast ? '时间已过' :
                    isInBreak ? '休息时间' : 
                    isInDayOff ? '特殊休息' : 
                    isBooked ? '已被预约' : 
                    isTooSoon ? '需提前预约' : '不可用'
          });
        }
        
        currentTime = slotEnd;
      }
    }
    
    res.json({
      success: true,
      data: {
        date,
        teacher_id: parseInt(finalTeacherId),
        min_duration: minDuration,
        max_duration: maxDuration,
        advance_hours: advanceHours,
        slots: availableSlots
      }
    });
  } catch (err) {
    console.error('获取可预约时间段失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 辅助函数：给时间字符串加分钟
function addMinutes(timeStr, minutes) {
  const [h, m, s] = timeStr.split(':').map(Number);
  const totalMinutes = h * 60 + m + minutes;
  const newH = Math.floor(totalMinutes / 60);
  const newM = totalMinutes % 60;
  return `${String(newH).padStart(2, '0')}:${String(newM).padStart(2, '0')}:00`;
}

// 辅助函数：判断两个时间段是否重叠
function timeRangesOverlap(start1, end1, start2, end2) {
  return start1 < end2 && end1 > start2;
}

module.exports = router;
