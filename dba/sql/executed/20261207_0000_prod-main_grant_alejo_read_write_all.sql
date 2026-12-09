-- Servidor: prod-main (production) | Base: postgres (los roles son globales al clúster)
-- Agrega a alejo a los roles predefinidos pg_read_all_data y pg_write_all_data. Pendiente de autorización.
BEGIN;
GRANT pg_read_all_data TO alejo;
GRANT pg_write_all_data TO alejo;
COMMIT;
