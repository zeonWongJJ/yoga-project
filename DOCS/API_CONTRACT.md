# 泰泰轻瑜伽智策系统 API 通讯契约 (V6)

## 1. 认证规范
- **Header**: `Authorization: Bearer <JWT_TOKEN>`
- **有效期**: 默认 7 天。

## 2. 标准响应结构
所有接口必须返回以下包裹格式：
```json
{
  "success": true,
  "data": { ... }, 
  "message": "执行成功"
}
```

## 3. 错误处理
当请求失败时，必须返回相应的 HTTP 状态码及错误详情：
- `401 Unauthorized`: Token 缺失或失效。
- `400 Bad Request`: 参数校验未通过。
- `500 Internal Server Error`: 系统逻辑异常。

## 4. 关键接口索引
- `POST /api/auth/login`: 会员/管理员登录。
- `POST /api/bookings`: 创建预约 (含预扣)。
- `PUT /api/bookings/:id/check-in`: 核销签到 (含结算)。
- `GET /api/stats/dashboard`: 经营看板数据。
