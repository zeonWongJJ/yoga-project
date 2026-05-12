/**
 * 数据库配置
 * 
 * 支持：
 * - MySQL 8.0 连接
 * - 连接池管理
 * - 环境变量配置
 */

const mysql = require('mysql2/promise');

// 数据库连接配置
const dbConfig = {
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 3306,
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'taitai_light',
  waitForConnections: true,
  connectionLimit: 10,  // 连接池大小
  queueLimit: 0,
  enableKeepAlive: true,
  keepAliveInitialDelay: 0
};

// 创建连接池
const pool = mysql.createPool(dbConfig);

/**
 * 执行 SQL 查询
 * @param {string} sql - SQL 语句
 * @param {Array} params - 参数
 * @returns {Promise<Array>} 查询结果
 */
async function query(sql, params = []) {
  const [rows] = await pool.execute(sql, params);
  return rows;
}

/**
 * 执行单条查询
 * @param {string} sql - SQL 语句
 * @param {Array} params - 参数
 * @returns {Promise<Object|null>} 单条结果
 */
async function queryOne(sql, params = []) {
  const rows = await query(sql, params);
  return rows.length > 0 ? rows[0] : null;
}

/**
 * 插入数据并返回 ID
 * @param {string} sql - INSERT 语句
 * @param {Array} params - 参数
 * @returns {Promise<number>} 插入的 ID
 */
async function insert(sql, params = []) {
  const [result] = await pool.execute(sql, params);
  return result.insertId;
}

/**
 * 更新数据并返回影响行数
 * @param {string} sql - UPDATE 语句
 * @param {Array} params - 参数
 * @returns {Promise<number>} 影响的行数
 */
async function update(sql, params = []) {
  const [result] = await pool.execute(sql, params);
  return result.affectedRows;
}

/**
 * 开启事务
 * @returns {Promise<Connection>} 数据库连接
 */
async function beginTransaction() {
  const connection = await pool.getConnection();
  await connection.beginTransaction();
  return connection;
}

/**
 * 提交事务
 * @param {Connection} connection - 数据库连接
 */
async function commit(connection) {
  await connection.commit();
  connection.release();
}

/**
 * 回滚事务
 * @param {Connection} connection - 数据库连接
 */
async function rollback(connection) {
  await connection.rollback();
  connection.release();
}

module.exports = {
  pool,
  query,
  queryOne,
  insert,
  update,
  beginTransaction,
  commit,
  rollback
};