# El cambio del equipo en el código · Taller 2 · Equipo 4

**Rol:** Ingeniero de datos (Julián Olaya) · **Entorno:** dev · **Mes:** 2024-01

Este documento explica qué se cambió en el pipeline, qué decisiones se tomaron (umbrales, límites, nulos, grano) y cómo se comprueba cada una. El código entró a `main` con el PR #4 (`t2-equipo-4`) y es el mismo que corrió en Glue el 27 de noviembre (`corrida1_dag.jpeg` y `corrida2_dag.jpeg`). Las consultas de verificación están en [`verificacion_cambio.sql`](verificacion_cambio.sql).

## 1. Qué se cambió, archivo por archivo

| Archivo | Función o constante | Qué hace |
|---|---|---|
| `src/pipeline/bronze.py` | `agregar_metadatos` | Agrega a cada fila `_fecha_ingesta`, `_id_lote`, `_hash_fila`, `_fuente` y `_archivo_origen`, en ese orden, sin tocar las columnas originales |
| `src/pipeline/silver.py` | `deduplicar` | Deja una fila por `_hash_fila` (`dropDuplicates(["_hash_fila"])`) |
| `src/pipeline/gold.py` | `equipo_4_rango_distancia`, `_rango_distancia`, `LIMITE_CORTO_MI`, `LIMITE_LARGO_MI` | La tabla de gold del equipo, registrada en `TABLAS_GOLD` |
| `src/pipeline/carga.py` | `DDL_EQUIPO_4_RANGO_DISTANCIA` | El `CREATE TABLE` de `BIGDATA.DEV.EQUIPO_4_RANGO_DISTANCIA`, registrado en `TABLAS_A_CARGAR` |

No se cambió `limpiar_viajes` ni `enriquecer`: la pregunta no necesita una columna nueva en silver, porque el rango se puede calcular en gold a partir de `distancia_mi`, que silver ya entrega limpia.

## 2. Decisiones de `agregar_metadatos` y `deduplicar`

- **El hash se calcula primero y solo con las columnas originales.** `hash_fila(df.columns)` se evalúa antes de añadir las otras cuatro columnas de metadatos. Si el hash incluyera `_id_lote` o `_fecha_ingesta`, dos ingestas del mismo archivo darían hashes distintos y `deduplicar` no reconocería las copias. Es la decisión de la que depende todo lo demás.
- **Los nulos cuentan en el hash.** `hash_fila` (de la casa) reemplaza cada nulo por un marcador antes de unir los textos, así que un nulo no se confunde con un texto vacío: dos filas que solo difieren en eso tienen hashes distintos.
- **Cuál fila se conserva entre las repetidas: cualquiera.** Dos filas con el mismo hash son idénticas en todas las columnas originales; solo pueden diferir en `_id_lote` y `_fecha_ingesta`. Por eso, tras un reproceso, silver tiene filas de los dos lotes (`COUNT(DISTINCT _id_lote) = 2`) sin tener duplicados.
- **Sin `_hash_fila`, la tabla pasa igual.** Si la columna no existe (bronze escrito antes de tener metadatos), `deduplicar` devuelve el DataFrame sin cambios en vez de fallar. Esa fue la situación de la corrida de las 15:28 (`antes_silver_duplicado.jpeg`: 0 hashes, silver duplicado).
- **Orden: limpiar y después deduplicar, en las tres tablas de silver.** `deduplicar(limpiar_viajes(...))`, y lo mismo en clima y taxi_zones. Así el cruce de `enriquecer` en gold no multiplica viajes por las copias de zonas o de clima.
- **Lo que no hace.** No detecta casi-duplicados que ya venían en el archivo de la TLC con algún campo distinto: encontramos 2 parejas así entre 19 650 023 viajes (detalle en `evidencia/verificaciones/README.md`, puntos 3 y 4). Se dejan, porque son filas distintas en el origen.

## 3. Decisiones de la tabla de gold `equipo_4_rango_distancia`

**Grano:** una fila por `fecha` (fecha de recogida) y `rango_distancia`. Con 31 días y 3 rangos son 93 filas.

| Columna | Tipo en gold | Tipo en Snowflake | Cómo se calcula |
|---|---|---|---|
| `fecha` | date | `DATE` | `pickup_date` de silver |
| `rango_distancia` | string | `VARCHAR` | `corto`, `medio` o `largo` (abajo) |
| `lluvia_mm` | double | `FLOAT` | `MAX(lluvia_mm)` del día |
| `viajes` | bigint | `NUMBER(38,0)` | `COUNT(*)` del grupo |
| `distancia_total_mi` | double | `FLOAT` | `ROUND(SUM(distancia_mi), 2)` |
| `ingreso_total` | double | `FLOAT` | `ROUND(SUM(total_pagado), 2)` |

**Umbrales y límites exactos.** Los límites están en dos constantes (`LIMITE_CORTO_MI = 2.0`, `LIMITE_LARGO_MI = 5.0`) para que cambiarlos sea un cambio de una línea:

- `corto`: `distancia_mi < 2.0`
- `medio`: `2.0 <= distancia_mi < 5.0` → un viaje de exactamente **2.0 millas es `medio`**
- `largo`: `distancia_mi >= 5.0` → un viaje de exactamente **5.0 millas es `largo`**

Es la misma definición del contrato (sección 4) y de `respuesta.sql`.

**Nulos.**

- `distancia_mi` nunca llega nula: `limpiar_viajes` descarta las distancias nulas, `<= 0` o `>= 100` (3 286 + 1 660 filas en enero). Por eso no existe un rango `desconocido`: todo viaje de silver cae en uno de los tres rangos, y la suma de `viajes` de gold es igual a las filas de silver.
- `lluvia_mm` puede llegar nula si faltara el clima de un día (`enriquecer` es un *left join*). No se inventa un valor: queda nula, y `respuesta.sql` excluye ese día con `WHERE LLUVIA_MM IS NOT NULL`. En enero de 2024 no faltó ningún día.

**Por qué `MAX` y no `SUM` para la lluvia.** La lluvia es un dato del día que `enriquecer` repite en cada viaje. Sumarla daría la lluvia multiplicada por el número de viajes. Todas las filas de un día tienen el mismo valor, así que `MAX` (o `MIN`) lo devuelve tal cual. En la tabla final la lluvia se repite en las tres filas de cada día: los días se cuentan con `COUNT(DISTINCT FECHA)` y la lluvia nunca se suma (trampa 1 del Taller 1).

**Redondeo.** Las sumas se redondean a 2 decimales al final, sobre el total del grupo, no viaje por viaje.

**Lo que la tabla no conserva.** No guarda `empresa` ni `borough`: la pregunta es agregada sobre todos los viajes y el contrato lo deja escrito. Para separar Uber de Lyft habría que añadir `empresa` al `groupBy` (y la columna al `CREATE TABLE`), con 186 filas en vez de 93.

## 4. Cómo se comprobó

| Qué | Cómo | Resultado |
|---|---|---|
| Pruebas de `agregar_metadatos` y `deduplicar` | `make test` (las pruebas de `tests/test_equipo_*.py`) | `OK`, sin la marca `PENDIENTE(equipo)`; 421 pruebas aprobadas y 1 omitida |
| CI del PR #4 | Los cinco checks de GitHub Actions | En verde |
| Corrida en Glue | `pipeline_taxi`, `glue_small`, `limite = todos`, `mes = 2024-01` | Cuatro tareas en `success`, dos veces (normal y reproceso) |
| Grano | `COUNT(*)` por `(fecha, rango_distancia)` | 93 grupos, ninguno repetido |
| Todo viaje cae en un rango | Filas de silver contra `SUM(viajes)` de gold | 19 650 023 = 19 650 023 |
| Reparto por rango | `SUM(viajes)` por rango | corto 7 175 895 · medio 6 512 281 · largo 5 961 847 |
| Deduplicación | Tabla de control tras el reproceso | silver leyó 39 327 860 y escribió 19 650 023 |

Las cuatro comprobaciones propias del cambio, que no estaban en `conciliacion.sql`, van en [`verificacion_cambio.sql`](verificacion_cambio.sql):

1. **La clasificación de gold coincide con una reclasificación independiente de silver** (Athena): se vuelve a clasificar cada viaje de silver con un `CASE` escrito a mano y se compara con la suma de `viajes` de gold por rango. Si algún límite estuviera mal implementado, las cifras no coincidirían.
2. **Los límites exactos** (Athena): cuántos viajes de silver tienen exactamente 2.0 y 5.0 millas, y en qué rango quedaron.
3. **La distancia promedio de cada rango está dentro de sus límites** (Snowflake): `DISTANCIA_TOTAL_MI / VIAJES` debe dar menos de 2 en `corto`, entre 2 y 5 en `medio` y 5 o más en `largo`, en cada fila.
4. **La lluvia es una sola por día** (Snowflake): cada fecha tiene exactamente un valor de `LLUVIA_MM` en sus tres filas, y ninguno es nulo.

Las consultas 1 y 2 leen solo `distancia_mi` y `mes` de silver, así que quedan muy por debajo del límite de 1 GB del workgroup `bigdata-wg`. Se corren en la cuenta de la anfitriona, que es donde está el lago de la entrega.

## 5. Costo del cambio en Glue

Escribir `deduplicar` hizo más lento el paso de silver: de 3:50 (código anterior) a 5:21 en la primera corrida con el código del equipo, porque `dropDuplicates` obliga a repartir las filas entre los workers para comparar los hashes. En el reproceso, silver tardó 7:21 porque leyó los dos lotes de bronze (39 327 860 filas). Gold, en cambio, no se encareció: la tabla del equipo es una agregación más sobre el mismo `enriquecido` y el paso completo bajó de 3:33 a 2:48. El detalle está en la sección 3.2 de `informe.md`.

## 6. Cómo repetir el cambio en otra cuenta

```bash
cd ~/bigdata && git switch main && git pull
make test
```

En Snowsight, con `USE ROLE BIGDATA_DEV; USE WAREHOUSE BIGDATA_WH; USE DATABASE BIGDATA;`, crear la tabla con el `DDL_EQUIPO_4_RANGO_DISTANCIA` de `carga.py` (con `{tabla}` = `BIGDATA.DEV.EQUIPO_4_RANGO_DISTANCIA`). Después, en el Airflow del Code Editor, lanzar `pipeline_taxi` con `computo = glue_small`, `limite = todos` y `mes = 2024-01`, y correr las consultas de `verificacion_cambio.sql`.
