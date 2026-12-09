-- Para bases ya creadas con la versión 1: agrega avatar y cambia 'Otro' por 'No definido'.
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS avatar TEXT NOT NULL DEFAULT 'avatares/t-invitado.png';
ALTER TABLE usuarios DROP CONSTRAINT IF EXISTS usuarios_sexo_check;
UPDATE usuarios SET sexo = 'No definido' WHERE sexo = 'Otro';
ALTER TABLE usuarios ADD CONSTRAINT usuarios_sexo_check
  CHECK (sexo IS NULL OR sexo IN ('Femenino','Masculino','No definido'));
UPDATE usuarios SET avatar = CASE sexo
  WHEN 'Femenino'  THEN 'avatares/t-pred-m.png'
  WHEN 'Masculino' THEN 'avatares/t-pred-h.png'
  ELSE 'avatares/t-invitado.png' END;