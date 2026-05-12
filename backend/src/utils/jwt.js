const jwt = require('jsonwebtoken');
const DEFAULT_DEV_SECRET = 'taitai_light_v6_secret';
const SECRET = process.env.JWT_SECRET || DEFAULT_DEV_SECRET;

if (!process.env.JWT_SECRET) {
    if (process.env.NODE_ENV === 'production') {
        throw new Error('JWT_SECRET must be configured in production');
    }
    console.warn('[AUTH] JWT_SECRET is not configured. Using development-only fallback secret.');
}

/**
 * 智策 JWT 工具 (V6 强类型版)
 */
class JwtUtils {
    /**
     * 生成 Token
     * @param {Object} payload 载荷 (需包含 type: 'admin' | 'member')
     */
    static generateToken(payload) {
        return jwt.sign(payload, SECRET, { expiresIn: '7d' });
    }

    static verifyToken(token) {
        try {
            return jwt.verify(token, SECRET);
        } catch (e) {
            return null;
        }
    }
}

module.exports = JwtUtils;
