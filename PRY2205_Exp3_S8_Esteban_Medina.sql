-- ============================================================
-- USUARIO SYSTEM
-- ============================================================

CREATE USER PRY2205_USER1 IDENTIFIED BY "User1.2026"
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP
  QUOTA UNLIMITED ON USERS;

CREATE USER PRY2205_USER2 IDENTIFIED BY "User2.2026"
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP;

GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;

CREATE ROLE PRY2205_ROL_D;
GRANT CREATE TABLE, CREATE VIEW, CREATE SYNONYM, CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;
GRANT PRY2205_ROL_D TO PRY2205_USER1;

CREATE ROLE PRY2205_ROL_P;
GRANT PRY2205_ROL_P TO PRY2205_USER2;

GRANT CREATE SEQUENCE, CREATE PROCEDURE, CREATE ROLE TO PRY2205_USER2;


-- ============================================================
-- USUARIO PRY2205_USER1
-- ============================================================

CREATE PUBLIC SYNONYM SYN_PRESTAMO          FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM SYN_ALUMNO            FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM SYN_LIBRO             FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM SYN_CARRERA           FOR PRY2205_USER1.CARRERA;
CREATE PUBLIC SYNONYM SYN_VALOR_MULTA       FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;
CREATE PUBLIC SYNONYM SYN_REBAJA_MULTA      FOR PRY2205_USER1.REBAJA_MULTA;
CREATE PUBLIC SYNONYM SYN_DETALLE_PRESTAMO  FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

CREATE SYNONYM SYN_DET_MENSUAL FOR DETALLE_PRESTAMO_MENSUAL;
CREATE SYNONYM SYN_ALU         FOR ALUMNO;
CREATE SYNONYM SYN_CAR         FOR CARRERA;

GRANT SELECT ON PRESTAMO             TO PRY2205_ROL_P;
GRANT SELECT ON ALUMNO               TO PRY2205_ROL_P;
GRANT SELECT ON LIBRO                TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA              TO PRY2205_ROL_P;
GRANT SELECT ON VALOR_MULTA_PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON REBAJA_MULTA         TO PRY2205_ROL_P;
GRANT SELECT, INSERT ON DETALLE_PRESTAMO_MENSUAL TO PRY2205_ROL_P;


-- ============================================================
-- USUARIO PRY2205_USER2 - CASO 2
-- ============================================================

CREATE SEQUENCE SEQ_DET_PRESTAMO_MENSUAL
  START WITH 1
  INCREMENT BY 1
  NOCACHE;

INSERT INTO SYN_DETALLE_PRESTAMO
  (correlativo, fecha_proceso, prestamoid, libro, ejemplarid,
   alumno, carrera, dias_atraso_devolucion, valor_multa)
SELECT SEQ_DET_PRESTAMO_MENSUAL.NEXTVAL,
       det.fecha_proceso,
       det.prestamoid,
       det.libro,
       det.ejemplarid,
       det.alumno,
       det.carrera,
       det.dias_atraso,
       det.valor_multa
FROM (
      SELECT TO_CHAR(SYSDATE, 'MM/YYYY') AS fecha_proceso,
             p.prestamoid AS prestamoid,
             l.nombre_libro AS libro,
             p.ejemplarid AS ejemplarid,
             INITCAP(a.nombre || ' ' || a.apaterno || ' ' || a.amaterno) AS alumno,
             c.descripcion AS carrera,
             GREATEST(TRUNC(NVL(p.fecha_entrega, p.fecha_termino)) - TRUNC(p.fecha_termino), 0) AS dias_atraso,
             ROUND(
                   NVL((SELECT MIN(v.valor_multa)
                          FROM SYN_VALOR_MULTA v
                         WHERE GREATEST(TRUNC(NVL(p.fecha_entrega, p.fecha_termino)) - TRUNC(p.fecha_termino), 0)
                               BETWEEN v.cant_dias_ini AND v.cant_dias_ter), 0)
                   * (1 - NVL((SELECT r.porc_rebaja_multa
                                 FROM SYN_REBAJA_MULTA r
                                WHERE r.carreraid = c.carreraid), 0) / 100)
                  ) AS valor_multa
        FROM SYN_PRESTAMO p
        JOIN SYN_LIBRO l   ON l.libroid   = p.libroid
        JOIN SYN_ALUMNO a  ON a.alumnoid  = p.alumnoid
        JOIN SYN_CARRERA c ON c.carreraid = a.carreraid
       WHERE TO_CHAR(p.fecha_inicio, 'MM/YYYY') = TO_CHAR(ADD_MONTHS(SYSDATE, -12), 'MM/YYYY')
       ORDER BY p.fecha_inicio, p.prestamoid
     ) det;

COMMIT;

SELECT correlativo            AS "CORRELATIVO",
       fecha_proceso          AS "FECHA_PROCESO",
       prestamoid             AS "PRESTAMOID",
       libro                  AS "LIBRO",
       ejemplarid             AS "EJEMPLARID",
       alumno                 AS "ALUMNO",
       carrera                AS "CARRERA",
       dias_atraso_devolucion AS "DIAS_ATRASO_DEVOLUCION",
       valor_multa            AS "VALOR_MULTA"
  FROM SYN_DETALLE_PRESTAMO
 WHERE fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
 ORDER BY correlativo;


-- ============================================================
-- USUARIO PRY2205_USER1 - CASO 3.1
-- ============================================================

CREATE OR REPLACE VIEW VW_RESUMEN_PRESTAMO_MENSUAL AS
SELECT ROWNUM AS correlativo,
       res.fecha_proceso,
       res.carrera,
       res.total_alumnos_carrera,
       res.total_alumnos_solicita_libro,
       res.total_devol_en_plazo,
       res.total_devol_fuera_plazo,
       res.valor_total_multa
FROM (
      SELECT d.fecha_proceso AS fecha_proceso,
             d.carrera AS carrera,
             tc.total_alumnos AS total_alumnos_carrera,
             COUNT(DISTINCT d.alumno) AS total_alumnos_solicita_libro,
             SUM(CASE WHEN d.dias_atraso_devolucion = 0 THEN 1 ELSE 0 END) AS total_devol_en_plazo,
             SUM(CASE WHEN d.dias_atraso_devolucion > 0 THEN 1 ELSE 0 END) AS total_devol_fuera_plazo,
             ROUND(SUM(NVL(d.valor_multa, 0))) AS valor_total_multa
        FROM SYN_DET_MENSUAL d
        JOIN (SELECT c.descripcion AS carrera,
                     COUNT(a.alumnoid) AS total_alumnos
                FROM SYN_CAR c
                JOIN SYN_ALU a ON a.carreraid = c.carreraid
               GROUP BY c.descripcion) tc
          ON tc.carrera = d.carrera
       WHERE d.fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
       GROUP BY d.fecha_proceso, d.carrera, tc.total_alumnos
       ORDER BY d.carrera ASC
     ) res
WITH READ ONLY;

SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL;


-- ============================================================
-- USUARIO PRY2205_USER1 - CASO 3.2
-- ============================================================

EXPLAIN PLAN FOR SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

CREATE INDEX IDX_DET_PREST_FECHA_CARRERA
  ON DETALLE_PRESTAMO_MENSUAL (fecha_proceso, carrera, alumno, dias_atraso_devolucion, valor_multa);

CREATE INDEX IDX_ALUMNO_CARRERA
  ON ALUMNO (carreraid, alumnoid);

CREATE INDEX IDX_CARRERA_DESCRIPCION
  ON CARRERA (descripcion, carreraid);

EXEC DBMS_STATS.GATHER_TABLE_STATS(ownname => 'PRY2205_USER1', tabname => 'DETALLE_PRESTAMO_MENSUAL', cascade => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(ownname => 'PRY2205_USER1', tabname => 'ALUMNO', cascade => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS(ownname => 'PRY2205_USER1', tabname => 'CARRERA', cascade => TRUE);

EXPLAIN PLAN FOR SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
