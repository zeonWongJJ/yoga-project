const express = require('express');
const http = require('http');
const path = require('path');
const app = express();

const PORT_WEB = 56055;
const WEB_DIR = path.join(__dirname, 'mobile-app/build/web');

// 1. 脚本纠错
app.use((req, res, next) => {
    if (req.url.endsWith('.dart.js')) {
        return res.sendFile(path.join(WEB_DIR, 'main.dart.js'));
    }
    next();
});

// 2. 💡 Express 5 绝对兼容的代理写法：不带通配符
app.use('/api', (req, res) => {
    console.log(`[Native Proxy] ${req.method} ${req.originalUrl}`);
    const options = {
        hostname: '127.0.0.1',
        port: 3000,
        path: req.originalUrl, // 使用 originalUrl
        method: req.method,
        headers: req.headers
    };

    const proxy = http.request(options, (targetRes) => {
        res.writeHead(targetRes.statusCode, targetRes.headers);
        targetRes.pipe(res, { end: true });
    });

    proxy.on('error', (err) => {
        res.status(502).json({ error: 'Backend unreachable', detail: err.message });
    });

    req.pipe(proxy, { end: true });
});

// 3. 静态托管
app.use(express.static(WEB_DIR));

// 4. SPA 兜底
app.use((req, res) => {
    if (req.url.startsWith('/api')) return res.status(404).send('Not Found');
    res.sendFile(path.join(WEB_DIR, 'index.html'));
});

app.listen(PORT_WEB, '0.0.0.0', () => {
    console.log(`\n🚀 [V6 EXPRESS 5 SAFE] RUNNING AT 56055`);
});
