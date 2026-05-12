/// 预约验证结果
class ValidationResult {
  final bool isValid;
  final String? errorCode;
  final String? message;

  ValidationResult({
    required this.isValid,
    this.errorCode,
    this.message,
  });

  factory ValidationResult.success() => ValidationResult(isValid: true);

  factory ValidationResult.error(String code, String message) =>
      ValidationResult(isValid: false, errorCode: code, message: message);
}

/// 排课数据模型
class Schedule {
  final String id;
  final String date;
  final String startTime;
  final String endTime;
  final int maxCapacity;
  final int currentCount;
  final int bookingDeadlineMinutes;
  final bool isCancelled;
  final bool isPaused;
  final String courseName;
  final String teacherName;

  Schedule({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.maxCapacity,
    required this.currentCount,
    this.bookingDeadlineMinutes = 120,
    this.isCancelled = false,
    this.isPaused = false,
    required this.courseName,
    required this.teacherName,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) => Schedule(
        id: json['id'].toString(),
        date: json['date'],
        startTime: json['start_time'],
        endTime: json['end_time'],
        maxCapacity: json['max_capacity'] ?? 20,
        currentCount: json['current_count'] ?? 0,
        bookingDeadlineMinutes: json['booking_deadline_minutes'] ?? 120,
        isCancelled: json['is_cancelled'] == 1,
        isPaused: json['is_paused'] == 1,
        courseName: json['course_name'] ?? '',
        teacherName: json['teacher_name'] ?? '',
      );
}

/// 会员卡数据模型
class MemberCard {
  final String id;
  final String name;
  final String type; // duration, count, value
  final int? remainingCount;
  final double? remainingValue;
  final String? expireDate;
  final bool isActive;

  MemberCard({
    required this.id,
    required this.name,
    required this.type,
    this.remainingCount,
    this.remainingValue,
    this.expireDate,
    this.isActive = true,
  });

  factory MemberCard.fromJson(Map<String, dynamic> json) => MemberCard(
        id: json['id'].toString(),
        name: json['card_name'] ?? json['name'] ?? '',
        type: json['type'] ?? 'count',
        remainingCount: json['remaining_count'],
        remainingValue: json['remaining_value'] != null
            ? double.parse(json['remaining_value'].toString())
            : null,
        expireDate: json['expire_date'],
        isActive: json['status'] == 1,
      );
}

/// 门店数据模型
class Store {
  final String id;
  final String name;
  final String businessHoursStart;
  final String businessHoursEnd;

  Store({
    required this.id,
    required this.name,
    this.businessHoursStart = '08:00',
    this.businessHoursEnd = '21:00',
  });

  factory Store.fromJson(Map<String, dynamic> json) => Store(
        id: json['id'].toString(),
        name: json['name'] ?? '',
        businessHoursStart: json['business_hours_start'] ?? '08:00',
        businessHoursEnd: json['business_hours_end'] ?? '21:00',
      );
}

/// 预约约束验证工具类
class BookingValidator {
  /// 验证课程时间约束
  /// - 课程开始时间必须大于当前时间
  /// - 预约截止时间检查
  static ValidationResult validateCourseTime(Schedule schedule, DateTime now) {
    // 解析课程开始时间
    final classDateTime = DateTime.parse('${schedule.date} ${schedule.startTime}');
    
    // 1. 课程已开始/已结束
    if (!classDateTime.isAfter(now)) {
      return ValidationResult.error(
        'COURSE_STARTED',
        '课程已开始或已结束，无法预约',
      );
    }
    
    // 2. 预约截止时间检查
    final deadlineMinutes = schedule.bookingDeadlineMinutes;
    final deadline = classDateTime.subtract(Duration(minutes: deadlineMinutes));
    
    if (now.isAfter(deadline)) {
      final remainingMinutes = classDateTime.difference(now).inMinutes;
      return ValidationResult.error(
        'BOOKING_DEADLINE_PASSED',
        '已超过预约截止时间，距开课仅剩 $remainingMinutes 分钟',
      );
    }
    
    return ValidationResult.success();
  }

  /// 验证课程状态约束
  static ValidationResult validateCourseStatus(Schedule schedule) {
    if (schedule.isCancelled) {
      return ValidationResult.error('COURSE_CANCELLED', '课程已取消');
    }
    
    if (schedule.isPaused) {
      return ValidationResult.error('COURSE_PAUSED', '课程已停课');
    }
    
    return ValidationResult.success();
  }

  /// 验证课程满员约束
  static ValidationResult validateCourseCapacity(Schedule schedule) {
    if (schedule.currentCount >= schedule.maxCapacity) {
      return ValidationResult.error('COURSE_FULL', '课程已满员');
    }
    
    return ValidationResult.success();
  }

  /// 验证会员卡约束
  static ValidationResult validateMemberCard(MemberCard card) {
    // 卡是否有效
    if (!card.isActive) {
      return ValidationResult.error('CARD_INVALID', '会员卡已失效');
    }
    
    // 次数卡
    if (card.type == 'count') {
      if (card.remainingCount == null || card.remainingCount! <= 0) {
        return ValidationResult.error('CARD_INSUFFICIENT_COUNT', '会员卡次数不足');
      }
    }
    
    // 储值卡
    if (card.type == 'value') {
      if (card.remainingValue == null || card.remainingValue! <= 0) {
        return ValidationResult.error('CARD_INSUFFICIENT_VALUE', '会员卡余额不足');
      }
    }
    
    // 期限卡
    if (card.type == 'duration') {
      if (card.expireDate != null) {
        final expireDate = DateTime.parse(card.expireDate!);
        if (expireDate.isBefore(DateTime.now())) {
          return ValidationResult.error('CARD_EXPIRED', '会员卡已过期');
        }
      }
    }
    
    return ValidationResult.success();
  }

  /// 验证营业时间约束
  static ValidationResult validateBusinessHours(
    String startTime,
    String endTime,
    Store store,
  ) {
    final businessStart = store.businessHoursStart;
    final businessEnd = store.businessHoursEnd;
    
    if (startTime.compareTo(businessStart) < 0 ||
        endTime.compareTo(businessEnd) > 0) {
      return ValidationResult.error(
        'STORE_CLOSED',
        '课程时间不在营业时间内（$businessStart-$businessEnd）',
      );
    }
    
    return ValidationResult.success();
  }

  /// 验证私教预约时间约束
  static ValidationResult validatePrivateBookingTime(
    String date,
    String startTime,
    String endTime,
    DateTime now,
    int minDurationMinutes,
    int maxDurationMinutes,
    int advanceBookingHours,
  ) {
    // 解析预约时间
    final bookingDateTime = DateTime.parse('$date $startTime');
    
    // 1. 预约时间必须大于当前时间
    if (!bookingDateTime.isAfter(now)) {
      return ValidationResult.error('COURSE_STARTED', '预约时间已过，无法预约');
    }
    
    // 2. 提前预约时间检查
    if (advanceBookingHours > 0) {
      final minAdvanceTime = now.add(Duration(hours: advanceBookingHours));
      if (bookingDateTime.isBefore(minAdvanceTime)) {
        return ValidationResult.error(
          'ADVANCE_BOOKING_REQUIRED',
          '需要提前 $advanceBookingHours 小时预约',
        );
      }
    }
    
    // 3. 预约时长检查
    final startParts = startTime.split(':');
    final endParts = endTime.split(':');
    final startMinutes = int.parse(startParts[0]) * 60 + int.parse(startParts[1]);
    final endMinutes = int.parse(endParts[0]) * 60 + int.parse(endParts[1]);
    final duration = endMinutes - startMinutes;
    
    if (duration < minDurationMinutes) {
      return ValidationResult.error(
        'DURATION_TOO_SHORT',
        '预约时长不能少于 $minDurationMinutes 分钟',
      );
    }
    
    if (duration > maxDurationMinutes) {
      return ValidationResult.error(
        'DURATION_TOO_LONG',
        '预约时长不能超过 $maxDurationMinutes 分钟',
      );
    }
    
    return ValidationResult.success();
  }

  /// 综合验证（团课/精品课）
  static List<ValidationResult> validateAll(
    Schedule schedule,
    MemberCard card,
    Store store,
    bool alreadyBooked,
  ) {
    final now = DateTime.now();
    final results = <ValidationResult>[];
    
    // 时间约束
    results.add(validateCourseTime(schedule, now));
    
    // 状态约束
    results.add(validateCourseStatus(schedule));
    
    // 满员约束
    results.add(validateCourseCapacity(schedule));
    
    // 会员卡约束
    results.add(validateMemberCard(card));
    
    // 营业时间约束
    results.add(validateBusinessHours(schedule.startTime, schedule.endTime, store));
    
    // 重复预约
    if (alreadyBooked) {
      results.add(ValidationResult.error('ALREADY_BOOKED', '您已预约过该课程'));
    }
    
    return results;
  }

  /// 获取所有错误消息
  static List<String> getErrorMessages(List<ValidationResult> results) {
    return results
        .where((r) => !r.isValid)
        .map((r) => r.message ?? '')
        .toList();
  }

  /// 判断是否全部通过
  static bool isAllValid(List<ValidationResult> results) {
    return results.every((r) => r.isValid);
  }
}