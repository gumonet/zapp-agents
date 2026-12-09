-- Auditoría de solo lectura: roles, atributos, membresías y permisos sobre tablas.
-- Uso: scripts/run-sql.sh <servidor> <base> sql/templates/audit_privileges.sql

\echo '== Roles y atributos =='
SELECT rolname, rolcanlogin AS login, rolsuper AS super, rolcreaterole AS createrole,
       rolcreatedb AS createdb, rolconnlimit AS conn_limit, rolvaliduntil AS valid_until
FROM pg_roles
WHERE rolname NOT LIKE 'pg\_%' AND rolname NOT LIKE 'rds%'
ORDER BY rolname;

\echo '== Membresías =='
SELECT m.rolname AS miembro, r.rolname AS rol
FROM pg_auth_members am
JOIN pg_roles r ON r.oid = am.roleid
JOIN pg_roles m ON m.oid = am.member
WHERE m.rolname NOT LIKE 'pg\_%' AND m.rolname NOT LIKE 'rds%'
ORDER BY 1, 2;

\echo '== Permisos sobre tablas (base actual) =='
SELECT grantee, table_schema, string_agg(DISTINCT privilege_type, ', ' ORDER BY privilege_type) AS privilegios,
       count(DISTINCT table_name) AS tablas
FROM information_schema.role_table_grants
WHERE table_schema NOT IN ('pg_catalog', 'information_schema')
GROUP BY grantee, table_schema
ORDER BY grantee, table_schema;

\echo '== Privilegios por defecto =='
SELECT pg_get_userbyid(d.defaclrole) AS dueño, n.nspname AS esquema, d.defaclobjtype AS tipo, d.defaclacl
FROM pg_default_acl d
LEFT JOIN pg_namespace n ON n.oid = d.defaclnamespace;
