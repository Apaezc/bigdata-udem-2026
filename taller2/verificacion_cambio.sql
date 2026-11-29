-- =====================================================================
-- TALLER 2 · verificacion_cambio.sql · EQUIPO 4
-- Rol: Ingeniero de datos (Julián Olaya) · Entorno: dev · Mes: 2024-01
-- =====================================================================
-- Comprueba que la tabla de gold del equipo (equipo_4_rango_distancia) hace lo que dice
-- taller2/cambio_ingenieria.md: los límites de los rangos, que todo viaje cae en un rango y que
-- la lluvia queda una sola vez por día. Complementa conciliacion.sql (que cuadra las capas) y
-- evidencia/verificaciones/README.md (que comprueba unicidad y grano).
--
--   PARTE A se corre en ATHENA (workgroup bigdata-wg, base bigdata_lake, us-east-2), una
--   sentencia por vez. Solo lee distancia_mi y mes de silver: muy por debajo del límite de 1 GB.
--   PARTE B se corre en SNOWSIGHT.
--
-- Definición que se comprueba (src/pipeline/gold.py, _rango_distancia):
--   corto : distancia_mi < 2.0
--   medio : 2.0 <= distancia_mi < 5.0   (2.0 exacto es medio)
--   largo : distancia_mi >= 5.0         (5.0 exacto es largo)
-- =====================================================================


-- =====================================================================
-- PARTE A · ATHENA
-- =====================================================================

-- A1. Reclasificación independiente: se vuelve a clasificar cada viaje de silver con un CASE
--     escrito a mano y se compara, rango por rango, con la suma de viajes que escribió gold.
--     Las dos columnas deben ser iguales en las tres filas y la diferencia, 0.
WITH silver_por_rango AS (
    SELECT CASE
               WHEN distancia_mi < 2.0 THEN 'corto'
               WHEN distancia_mi < 5.0 THEN 'medio'
               ELSE 'largo'
           END       AS rango_distancia,
           count(*)  AS viajes_silver
    FROM bigdata_lake.dev_silver_fhvhv
    WHERE mes = '2024-01'
    GROUP BY 1
),
gold_por_rango AS (
    SELECT rango_distancia, sum(viajes) AS viajes_gold
    FROM bigdata_lake.dev_gold_equipo_4_rango_distancia
    WHERE mes = '2024-01'
    GROUP BY 1
)
SELECT s.rango_distancia,
       s.viajes_silver,
       g.viajes_gold,
       s.viajes_silver - g.viajes_gold AS diferencia
FROM silver_por_rango s
FULL OUTER JOIN gold_por_rango g ON s.rango_distancia = g.rango_distancia
ORDER BY s.rango_distancia;
-- Resultado esperado (cifras de gold ya medidas, evidencia/conciliacion_rangos.jpeg):
--   corto 7 175 895 · largo 5 961 847 · medio 6 512 281, diferencia 0 en las tres.
-- Interpretación: si un límite estuviera implementado al revés (por ejemplo, <= 2.0 en vez de
-- < 2.0), los viajes de exactamente 2.0 mi cambiarían de rango y las cifras no coincidirían.
-- Resultado obtenido: <pegar al correr>


-- A2. Los límites exactos: cuántos viajes tienen exactamente 2.0 y 5.0 millas, y fuera de
--     ellos, la distancia mínima y máxima de cada rango.
SELECT CASE
           WHEN distancia_mi < 2.0 THEN 'corto'
           WHEN distancia_mi < 5.0 THEN 'medio'
           ELSE 'largo'
       END                                      AS rango_distancia,
       count(*)                                 AS viajes,
       min(distancia_mi)                        AS distancia_min,
       max(distancia_mi)                        AS distancia_max,
       count_if(distancia_mi = 2.0)             AS viajes_en_2_0,
       count_if(distancia_mi = 5.0)             AS viajes_en_5_0
FROM bigdata_lake.dev_silver_fhvhv
WHERE mes = '2024-01'
GROUP BY 1
ORDER BY distancia_min;
-- Resultado esperado:
--   corto : distancia_min > 0, distancia_max < 2.0, viajes_en_2_0 = 0, viajes_en_5_0 = 0
--   medio : distancia_min = 2.0, distancia_max < 5.0, viajes_en_2_0 > 0 (los de 2.0 van aquí)
--   largo : distancia_min = 5.0, distancia_max < 100, viajes_en_5_0 > 0 (los de 5.0 van aquí)
-- Interpretación: los viajes de 2.0 y 5.0 mi exactos aparecen solo en medio y largo, como dice
-- la definición; y ningún viaje supera 100 mi porque silver ya los descartó.
-- Resultado obtenido: <pegar al correr>


-- =====================================================================
-- PARTE B · SNOWSIGHT
-- =====================================================================
USE ROLE BIGDATA_DEV;
USE WAREHOUSE BIGDATA_WH;
USE DATABASE BIGDATA;

-- B1. La distancia promedio de cada fila cae dentro de los límites de su rango. Devuelve solo
--     las filas que NO cumplen: debe salir vacía.
SELECT FECHA,
       RANGO_DISTANCIA,
       VIAJES,
       ROUND(DISTANCIA_TOTAL_MI / VIAJES, 3) AS DISTANCIA_PROMEDIO
FROM BIGDATA.DEV.EQUIPO_4_RANGO_DISTANCIA
WHERE NOT (
       (RANGO_DISTANCIA = 'corto' AND DISTANCIA_TOTAL_MI / VIAJES <  2.0)
    OR (RANGO_DISTANCIA = 'medio' AND DISTANCIA_TOTAL_MI / VIAJES >= 2.0
                                  AND DISTANCIA_TOTAL_MI / VIAJES <  5.0)
    OR (RANGO_DISTANCIA = 'largo' AND DISTANCIA_TOTAL_MI / VIAJES >= 5.0)
)
ORDER BY FECHA, RANGO_DISTANCIA;
-- Resultado esperado: 0 filas.
-- Interpretación: un promedio fuera de su rango solo es posible si algún viaje se clasificó
-- mal. (Lo contrario no es prueba completa, por eso A1 y A2 miran viaje por viaje.)
-- Resultado obtenido: <pegar al correr>


-- B2. Resumen por rango en Snowflake: viajes, días y distancia promedio del mes.
SELECT RANGO_DISTANCIA,
       COUNT(*)                                          AS FILAS,
       COUNT(DISTINCT FECHA)                             AS DIAS,
       SUM(VIAJES)                                       AS VIAJES,
       ROUND(SUM(DISTANCIA_TOTAL_MI) / SUM(VIAJES), 2)   AS DISTANCIA_PROMEDIO_MI,
       ROUND(SUM(INGRESO_TOTAL) / SUM(VIAJES), 2)        AS INGRESO_PROMEDIO_USD
FROM BIGDATA.DEV.EQUIPO_4_RANGO_DISTANCIA
GROUP BY RANGO_DISTANCIA
ORDER BY DISTANCIA_PROMEDIO_MI;
-- Resultado esperado: 31 filas y 31 días por rango; viajes iguales a A1
-- (corto 7 175 895, medio 6 512 281, largo 5 961 847; total 19 650 023).
-- El promedio ponderado se calcula con las sumas, no promediando los promedios de cada día.
-- Resultado obtenido: <pegar al correr>


-- B3. La lluvia es una sola por día y no hay días sin clima.
SELECT COUNT(*)                                             AS FECHAS,
       COUNT_IF(VALORES_LLUVIA <> 1)                        AS FECHAS_CON_LLUVIA_DISTINTA,
       COUNT_IF(FILAS_SIN_LLUVIA > 0)                       AS FECHAS_SIN_CLIMA,
       COUNT_IF(FILAS <> 3)                                 AS FECHAS_SIN_LOS_3_RANGOS
FROM (
    SELECT FECHA,
           COUNT(*)                    AS FILAS,
           COUNT(DISTINCT LLUVIA_MM)   AS VALORES_LLUVIA,
           COUNT_IF(LLUVIA_MM IS NULL) AS FILAS_SIN_LLUVIA
    FROM BIGDATA.DEV.EQUIPO_4_RANGO_DISTANCIA
    GROUP BY FECHA
);
-- Resultado esperado: FECHAS 31 y las otras tres columnas en 0.
-- Interpretación: MAX(lluvia_mm) en gold devolvió el valor del día sin alterarlo, y cada día
-- tiene sus tres rangos; por eso respuesta.sql puede contar días con COUNT(DISTINCT FECHA) y
-- clasificar el día con el LLUVIA_MM de cualquiera de sus filas.
-- Resultado obtenido: <pegar al correr>
