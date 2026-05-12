const db = require('./src/db');

async function checkSchedules() {
    try {
        const [rows] = await db.query('SELECT id, date, start_time, store_id, status FROM schedule');
        console.log('Total schedules:', rows.length);
        console.log('Sample rows:', JSON.stringify(rows, null, 2));
        process.exit(0);
    } catch (err) {
        console.error(err);
        process.exit(1);
    }
}

checkSchedules();
