-- ⚠️ DESTRUCTIVO — solo con consentimiento explícito del usuario, para ese usuario concreto.
-- run-sql.sh exige --allow-destructive para ejecutarlo.
-- Variables: username, reassign_to (rol que recibirá los objetos que posea el usuario)
-- Ejecutar en CADA base donde el usuario tenga objetos o permisos.

\set ON_ERROR_STOP on
BEGIN;
REASSIGN OWNED BY :"username" TO :"reassign_to";
DROP OWNED BY :"username";   -- revoca sus permisos en esta base
DROP ROLE :"username";       -- fallará si aún tiene permisos en otra base: repetir ahí primero
COMMIT;
