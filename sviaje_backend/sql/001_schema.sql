-- SViaje · esquema inicial (PostgreSQL 13+)
CREATE TABLE IF NOT EXISTS usuarios (
  id                UUID PRIMARY KEY,
  nombre_completo   TEXT        NOT NULL,
  nombre_corto      TEXT        NOT NULL,           -- "Nombre Apellido" que se muestra
  email             TEXT        NOT NULL UNIQUE,    -- siempre en minúsculas
  password_hash     TEXT,                           -- NULL si solo usa Google
  google_id         TEXT        UNIQUE,
  sexo              TEXT        CHECK (sexo IS NULL OR sexo IN ('Femenino','Masculino','No definido')),
  departamento      TEXT,
  fecha_nacimiento  DATE,
  avatar            TEXT        NOT NULL DEFAULT 'avatares/t-invitado.png',
  plan              TEXT        NOT NULL DEFAULT 'registrado' CHECK (plan IN ('registrado','premium')),
  premium_hasta     TIMESTAMPTZ,
  nivel             INTEGER     NOT NULL DEFAULT 0 CHECK (nivel BETWEEN 0 AND 200),
  xp                INTEGER     NOT NULL DEFAULT 0 CHECK (xp >= 0),
  monedas           INTEGER     NOT NULL DEFAULT 0 CHECK (monedas >= 0),
  intentos_fallidos INTEGER     NOT NULL DEFAULT 0,
  bloqueado_hasta   TIMESTAMPTZ,
  creado_en         TIMESTAMPTZ NOT NULL DEFAULT now(),
  actualizado_en    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
  id          UUID PRIMARY KEY,
  usuario_id  UUID        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  token_hash  TEXT        NOT NULL UNIQUE,   -- SHA-256 del token (nunca el token en claro)
  expira_en   TIMESTAMPTZ NOT NULL,
  revocado_en TIMESTAMPTZ,
  creado_en   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_refresh_usuario ON refresh_tokens(usuario_id);