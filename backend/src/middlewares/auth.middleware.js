const JwtUtils = require('../utils/jwt');

function deny(res, message = '无权访问', status = 403) {
    return res.status(status).json({ success: false, message });
}

/**
 * 智策认证拦截器 (V6 统一版)
 */
function protect(req, res, next) {
    let token;
    if (req.headers.authorization && req.headers.authorization.startsWith('Bearer')) {
        token = req.headers.authorization.split(' ')[1];
    }

    if (!token) {
        return res.status(401).json({ success: false, message: '未授权，请先登录' });
    }

    const decoded = JwtUtils.verifyToken(token);
    if (!decoded) {
        return res.status(401).json({ success: false, message: '凭证已过期或无效' });
    }

    // 🌟 将 Token 载荷注入 req.user
    // Admin: { id, username, type: 'admin', is_platform_user, storeId, storeIds, permissions }
    // Member: { phone, type: 'member' }
    req.user = decoded;
    
    const headerStoreId = req.headers['x-store-id'];
    const requestedStoreId = headerStoreId ? Number(headerStoreId) : undefined;

    if (decoded.type === 'admin') {
        const accessibleStoreIds = Array.isArray(decoded.storeIds)
            ? decoded.storeIds.map(Number).filter(Number.isFinite)
            : [];

        if (requestedStoreId && !decoded.is_platform_user && !accessibleStoreIds.includes(requestedStoreId)) {
            return res.status(403).json({ success: false, message: '无权访问该门店数据' });
        }

        req.storeId = requestedStoreId || decoded.storeId || accessibleStoreIds[0] || 1;
    } else {
        req.storeId = requestedStoreId || decoded.storeId || 1;
    }
    
    next();
}

function requireAdmin(req, res, next) {
    if (req.user?.type !== 'admin') {
        return deny(res, '仅管理员可操作');
    }
    next();
}

function requireMember(req, res, next) {
    if (req.user?.type !== 'member' || !req.user?.phone) {
        return deny(res, '仅会员可操作');
    }
    next();
}

function requirePlatform(req, res, next) {
    if (req.user?.type !== 'admin' || !req.user?.is_platform_user) {
        return deny(res, '仅平台管理员可操作');
    }
    next();
}

module.exports = {
    protect,
    requireAdmin,
    requireMember,
    requirePlatform
};
