const http = require('http');

const endpoints = [
    '/api/stores/1',
    '/api/banners',
    '/api/staff',
    '/api/dynamics',
    '/api/schedules',
    '/api/members',
    '/api/members/profile',
    '/api/stats/dashboard',
    '/api/comments/dynamic/1'
];

console.log('\n🔍 [V6 Diagnostic Tool] Starting full system check...\n');

let pass = 0;
let fail = 0;

endpoints.forEach(ep => {
    http.get(`http://127.0.0.1:3000${ep}`, (res) => {
        let data = '';
        res.on('data', chunk => data += chunk);
        res.on('end', () => {
            try {
                const json = JSON.parse(data);
                if (json.success === true) {
                    console.log(`✅ [PASS] ${ep}`);
                    pass++;
                } else {
                    console.log(`❌ [FAIL] ${ep} (Status: ${res.statusCode}, Success: false)`);
                    fail++;
                }
            } catch (e) {
                console.log(`🔥 [CRASH] ${ep} (Not a JSON)`);
                fail++;
            }
        });
    }).on('error', (e) => {
        console.log(`💀 [OFFLINE] ${ep}`);
        fail++;
    });
});

setTimeout(() => {
    console.log(`\n📊 Diagnostic Finished: ${pass} Passed, ${fail} Failed.`);
    if (fail > 0) console.log('⚠️ Action required: Check the failures above.');
    else console.log('✨ System healthy. Go ahead with development!');
}, 2000);
