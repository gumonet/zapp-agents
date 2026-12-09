-- PLANTILLA BASE: grupo de SOLO LECTURA sobre un esquema.
-- Copiar a sql/pending/ y ajustar a lo que se defina para el grupo (tablas, esquemas, etc.).
-- Variables: group_name, db, schema, objects_owner
-- Falla si el grupo ya existe: los grupos existentes NO se modifican sin autorización explícita.

\set ON_ERROR_STOP on
BEGIN;

CREATE ROLE :"group_name" NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;

GRANT CONNECT ON DATABASE :"db" TO :"group_name";
GRANT USAGE ON SCHEMA :"schema" TO :"group_name";
GRANT SELECT ON ALL TABLES IN SCHEMA :"schema" TO :"group_name";
GRANT SELECT ON ALL SEQUENCES IN SCHEMA :"schema" TO :"group_name";

-- Tablas futuras creadas por el dueño de los objetos
-- (si falla con "must be member of role": GRANT <objects_owner> TO <admin_user>;)
ALTER DEFAULT PRIVILEGES FOR ROLE :"objects_owner" IN SCHEMA :"schema"
  GRANT SELECT ON TABLES TO :"group_name";
ALTER DEFAULT PRIVILEGES FOR ROLE :"objects_owner" IN SCHEMA :"schema"
  GRANT SELECT ON SEQUENCES TO :"group_name";

COMMIT;
