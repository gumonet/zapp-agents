-- Crea un usuario con login y lo agrega a grupos YA EXISTENTES. No modifica los grupos.
-- Ejecutar vía scripts/create-user.sh (requiere psql >= 15).
-- Variables: username, groups (lista separada por comas), valid_until, conn_limit,
--            stmt_timeout, read_only_session (on|off)
-- Contraseña: variable de entorno DBA_NEW_USER_PASSWORD.

\set ON_ERROR_STOP on
\getenv user_password DBA_NEW_USER_PASSWORD

BEGIN;

-- 1. Validar grupos: deben existir y no ser roles con login (evita heredar la identidad de otro usuario)
SELECT format('DO $x$ BEGIN RAISE EXCEPTION %L; END $x$',
              'Grupos inexistentes: ' || string_agg(g, ', '))
FROM unnest(string_to_array(:'groups', ',')) AS g
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = g)
HAVING count(*) > 0 \gexec

SELECT format('DO $x$ BEGIN RAISE EXCEPTION %L; END $x$',
              'Estos roles tienen LOGIN y no se usan como grupo: ' || string_agg(rolname, ', '))
FROM pg_roles
WHERE rolname = ANY (string_to_array(:'groups', ',')) AND rolcanlogin
HAVING count(*) > 0 \gexec

-- 2. Usuario sin atributos elevados (los accesos vienen solo de sus grupos)
CREATE ROLE :"username" WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION INHERIT
  PASSWORD :'user_password'
  CONNECTION LIMIT :conn_limit
  VALID UNTIL :'valid_until';

-- 3. Membresías
SELECT format('GRANT %I TO %I', g, :'username')
FROM unnest(string_to_array(:'groups', ',')) AS g \gexec

-- 4. Salvaguardas de sesión
ALTER ROLE :"username" SET statement_timeout = :'stmt_timeout';
ALTER ROLE :"username" SET idle_in_transaction_session_timeout = '60s';
ALTER ROLE :"username" SET default_transaction_read_only = :'read_only_session';

COMMIT;

-- 5. Resumen de lo que hereda
SELECT r.rolname AS grupo, r.rolsuper AS super, r.rolcreaterole AS createrole, r.rolcreatedb AS createdb
FROM pg_auth_members am
JOIN pg_roles r ON r.oid = am.roleid
WHERE am.member = (SELECT oid FROM pg_roles WHERE rolname = :'username');
