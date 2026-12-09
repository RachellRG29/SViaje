require('dotenv').config();
const fs = require('fs');
const path = require('path');
const { Pool } = require('pg');

// Aplica los archivos de /sql en orden, cada uno UNA sola vez (se anotan en "migraciones").
(async () => {
    const pool = new Pool({ connectionString: process.env.DATABASE_URL });
    await pool.query('CREATE TABLE IF NOT EXISTS migraciones (nombre TEXT PRIMARY KEY, aplicada_en TIMESTAMPTZ NOT NULL DEFAULT now())');
    const hechas = new Set((await pool.query('SELECT nombre FROM migraciones')).rows.map((r) => r.nombre));
    const dir = path.join(__dirname, '..', 'sql');
    for (const f of fs.readdirSync(dir).filter((x) => x.endsWith('.sql')).sort()) {
        if (hechas.has(f)) { console.log('ya aplicada', f); continue; }
        const sql = fs.readFileSync(path.join(dir, f), 'utf8').replace(/^\uFEFF/, '');
        const c = await pool.connect();
        try {
            await c.query('BEGIN');
            await c.query(sql);
            await c.query('INSERT INTO migraciones (nombre) VALUES ($1)', [f]);
            await c.query('COMMIT');
            console.log('OK', f);
        } catch (e) { await c.query('ROLLBACK'); throw e; } finally { c.release(); }
    }
    await pool.end();
})().catch((e) => { console.error(e.message); process.exit(1); });