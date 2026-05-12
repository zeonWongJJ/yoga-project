# 泰泰轻瑜伽智策系统 V6 数据库设计规范 (Baseline V6.24)

## 1. 核心设计原则
- **多租户隔离**：几乎所有业务表必须包含 `store_id` 字段，并建立索引。
- **RBAC 权限**：账号 (`admin_user`) 与业务角色 (`staff`) 彻底分离。账号通过 `admin_user_role` 绑定权限。
- **性能冗余**：`booking` 表冗余存储课程、老师、时间信息，以支持经营看板的高性能查询，避免频繁 JOIN `schedule` 大表。

## 2. 关键领域模型

### 2.1 SaaS 平台域
- `merchant`: 顶级商户主体。
- `merchant_application`: 记录入驻审批流，审批通过后自动级联创建 `store` 和主管理员账号。
- `admin_user`: 后台系统登录主体。

### 2.2 教务与教研域
- `course`: 定义课程元数据（时长、难度、适用卡项）。
- `schedule`: 具体的排课排班，具有 `fee`（消耗点数）属性。
- `booking`: 核心预约记录，包含 `waiting`（排队）状态。

### 2.3 资产与财务域
- `card_template`: 卡项标准（计次卡、储值卡、期限卡）。
- `member_card`: 会员持有的实际资产。
- `consumption`: 每一笔资产变动的唯一事实来源。

## 3. 字段命名规范
- 布尔值使用 `TINYINT(1)`，例如 `is_published`。
- 金额使用 `DECIMAL(10,2)`。
- 手机号统一为 `VARCHAR(20)`。
- JSON 数据使用 `JSON` 类型（如 `course.allowed_cards`）。

## 4. 索引策略
- 每个查询高频使用的 `store_id` 必须有独立索引或复合索引前缀。
- 唯一性约束必须通过 `UNIQUE KEY` 保证（如 `admin_user.username`）。
