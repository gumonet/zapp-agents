-- PLANTILLA BASE: grupo de LECTURA/ESCRITURA de datos (DML) sobre un esquema. Sin DDL, sin TRUNCATE.
-- Copiar a sql/pending/ y ajustar a lo que se defina para el grupo.
-- Variables: group_name, db, schema, objects_owner
-- Falla si el grupo ya existe: los grupos existentes NO se modifican sin autorización explícita.

\set ON_ERROR_STOP on
BEGIN;

CREATE ROLE :"group_name" NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;

GRANT CONNECT ON DATABASE :"db" TO :"group_name";
GRANT USAGE ON SCHEMA :"schema" TO :"group_name";
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA :"schema" TO :"group_name";
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA :"schema" TO :"group_name";

-- Objetos futuros del dueño
-- (si falla con "must be member of role": GRANT <objects_owner> TO <admin_user>;)
ALTER DEFAULT PRIVILEGES FOR ROLE :"objects_owner" IN SCHEMA :"schema"
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO :"group_name";
ALTER DEFAULT PRIVILEGES FOR ROLE :"objects_owner" IN SCHEMA :"schema"
  GRANT USAGE, SELECT ON SEQUENCES TO :"group_name";

COMMIT;
