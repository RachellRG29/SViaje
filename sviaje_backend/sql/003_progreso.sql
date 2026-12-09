-- SViaje · progreso del jugador: coleccionables, cofres abiertos, evento de SViajito.
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS marco_sel  TEXT NOT NULL DEFAULT 'azul';
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS fondo_sel  TEXT NOT NULL DEFAULT 'predeterminado';
-- Monedas de prueba mientras no exista el pago real.
ALTER TABLE usuarios ALTER COLUMN monedas SET DEFAULT 500;
UPDATE usuarios SET monedas = 500 WHERE monedas = 0;

-- Lo que la persona tiene: 'marco:x', 'fondo:x', 'sticker:pack/archivo', 'articulo:id'.
-- (Lo que viene abierto desde el inicio no se guarda: lo pone el catálogo.)
CREATE TABLE IF NOT EXISTS coleccion (
  usuario_id  UUID        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  clave       TEXT        NOT NULL,
  origen      TEXT        NOT NULL,            -- cofre | compra | intercambio
  obtenido_en TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (usuario_id, clave)
);

-- Historial de cofres abiertos (sirve de límite diario y de auditoría).
CREATE TABLE IF NOT EXISTS aperturas (
  id         UUID PRIMARY KEY,
  usuario_id UUID        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  origen     TEXT        NOT NULL,             -- mapa | sviajito
  tipo       TEXT        NOT NULL,
  premio     TEXT,
  xp         INTEGER     NOT NULL,
  monedas    INTEGER     NOT NULL,
  creado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_aperturas_usuario ON aperturas(usuario_id, creado_en);

-- SViajito visita una vez al año: el cofre que sortea se guarda aquí.
CREATE TABLE IF NOT EXISTS eventos_sviajito (
  usuario_id UUID        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  anio       INTEGER     NOT NULL,
  tipo       TEXT        NOT NULL,
  reclamado  BOOLEAN     NOT NULL DEFAULT false,
  creado_en  TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (usuario_id, anio)
);