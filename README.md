# PRY2205 - Experiencia 3 Semana 8 - Forma B

**Asignatura:** Consulta de Bases de Datos (PRY2205)

**Actividad:** Aplicando control de acceso a bases de datos

**Alumno:** Esteban Medina Vásquez

**Institución:** Duoc UC

## Descripción

Script SQL para el caso de la biblioteca de DBMS College. Se crean usuarios, roles y sinónimos aplicando el principio de mínimo privilegio, se genera el informe mensual de préstamos y se optimiza la consulta del resumen con índices.

## Contenido

- `PRY2205_Exp3_S8_Esteban_Medina.sql`: script completo, ordenado por usuario.

## Orden de ejecución

1. **SYSTEM**: creación de PRY2205_USER1 y PRY2205_USER2, roles PRY2205_ROL_D y PRY2205_ROL_P y privilegios de sistema.
2. **PRY2205_USER1**: ejecutar el script de creación y poblado de tablas entregado en la actividad, y luego crear los sinónimos públicos y privados y otorgar los privilegios sobre objetos al rol PRY2205_ROL_P.
3. **PRY2205_USER2 (Caso 2)**: creación de la secuencia SEQ_DET_PRESTAMO_MENSUAL e inserción en DETALLE_PRESTAMO_MENSUAL de los préstamos del mismo mes del año anterior, con días de atraso y valor de multa con rebaja por convenio.
4. **PRY2205_USER1 (Caso 3.1)**: creación de la vista VW_RESUMEN_PRESTAMO_MENSUAL (solo lectura), con el resumen por carrera.
5. **PRY2205_USER1 (Caso 3.2)**: plan de ejecución antes y después de crear los índices IDX_DET_PREST_FECHA_CARRERA, IDX_ALUMNO_CARRERA e IDX_CARRERA_DESCRIPCION.

## Requisitos

- Oracle Database XE 21c (PDB XEPDB1)
- Oracle SQL Developer
