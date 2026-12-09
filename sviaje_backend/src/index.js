require('dotenv').config();
const { Pool } = require('pg');
const { createApp } = require('./app');

const pool = new Pool({
    connectionString: process.env.DATABASE_URL,
    ssl: process.env.PGSSL === 'true' ? { rejectUnauthorized: false } : undefined,
});
const app = createApp({
    pool,
    jwtSecret: process.env.JWT_SECRET,
    googleClientId: process.env.GOOGLE_WEB_CLIENT_ID,
    dev: process.env.NODE_ENV !== 'production',
});
const port = process.env.PORT || 3000;
app.listen(port, '0.0.0.0', () => console.log(`SViaje API en http://localhost:${port}`));