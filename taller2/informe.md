# Informe final – Taller 2
## Big Data e Ingeniería de Datos – UdeM
**Equipo 4 | Análisis de viajes y lluvia en NYC**

### 1. Pregunta de análisis

En enero de 2024, ¿los viajes largos (5 millas o más) disminuyen más que los cortos (menos de 2 millas) los días con lluvia en NYC?

### 2. Datos y metodología

Se procesaron los datos de viajes de Uber y Lyft correspondientes a enero de 2024 y se integraron con la información diaria del clima.

Los viajes se agruparon en tres rangos:

- Cortos: menos de 2 millas.
- Medios: desde 2 millas y menos de 5.
- Largos: 5 millas o más.

Se clasificaron como lluviosos los días con precipitación igual o superior a 1 mm y como secos aquellos con precipitación inferior a 1 mm. Se excluyeron de la comparación las fechas sin información climática.

La tabla Gold `equipo_4_rango_distancia` contiene 93 registros, correspondientes a 31 fechas y tres rangos de distancia.

### 3. Resultados R1: comparación general

Se comparó el promedio diario de viajes en días lluviosos frente al promedio en días secos.

| Rango | Promedio lluvioso | Promedio seco | Variación |
|---|---:|---:|---:|
| Corto | 240.658,29 | 223.922,35 | +7,47 % |
| Medio | 214.001,79 | 206.838,65 | +3,46 % |
| Largo | 193.365,57 | 191.454,65 | +1,00 % |

En los tres rangos el promedio de viajes fue mayor en días lluviosos. Sin embargo, el aumento fue menor en los viajes largos que en los cortos.

Por lo tanto, los resultados no muestran una disminución de los viajes largos durante la lluvia; muestran un crecimiento comparativamente menor.

### 4. Resultados R2: comparación por día de la semana

Se repitió la comparación separando los resultados por día de la semana, para evitar que las diferencias en la distribución de días laborales y fines de semana explicaran por sí solas el comportamiento observado.

| Día | Cortos | Largos |
|---|---:|---:|
| Domingo | +5,10 % | -5,92 % |
| Lunes | +25,41 % | +4,03 % |
| Martes | -2,22 % | +0,26 % |
| Miércoles | +3,75 % | +6,29 % |
| Jueves | +8,45 % | +10,72 % |
| Viernes | -4,74 % | -8,05 % |
| Sábado | -8,55 % | -8,05 % |

Los resultados presentan comportamientos distintos según el día. Los viajes largos disminuyen en algunos días y aumentan en otros, por lo que no se observa un patrón uniforme asociado con la lluvia.

Algunas comparaciones cuentan con pocas fechas observadas, así que los resultados deben interpretarse como descriptivos.

### 5. Validaciones y conciliación

La tabla Gold presentó 93 registros y 93 combinaciones únicas de fecha y rango de distancia.

En la conciliación se obtuvo:

- Viajes en Silver: 19.650.024.
- Viajes en Gold: 19.650.025.
- Diferencia: 1 viaje adicional en Gold.

Durante la revisión se encontró que la tabla Silver de zonas tenía 266 registros y 265 identificadores distintos. El identificador `LocationID = 1` aparecía dos veces con información idéntica de Newark Airport. Esta duplicidad podría explicar la diferencia observada al enriquecer los viajes, pero no se verificó como causa definitiva.

Por transparencia, la conciliación se reporta con esa diferencia y no como una coincidencia exacta.

### 6. Conclusión

Con los datos procesados de enero de 2024 no se puede afirmar que los viajes largos disminuyan más que los cortos durante los días lluviosos.

En la comparación general, los viajes de los tres rangos presentan promedios mayores en días lluviosos, aunque el aumento es mucho menor en los viajes largos. Al controlar por día de la semana, el comportamiento varía y no se identifica una disminución constante de los viajes largos.

Los resultados permiten describir diferencias entre días lluviosos y secos, pero no demostrar una relación causal entre la lluvia y la cantidad de viajes.

### 7. Limitaciones

- El análisis corresponde únicamente a enero de 2024.
- Algunas comparaciones por día de la semana tienen pocas fechas observadas.
- La conciliación entre Silver y Gold presenta una diferencia de un viaje que quedó identificada y documentada.
- Los resultados son descriptivos y no deben interpretarse como evidencia de causalidad.

### 8. Ejecuciones

Las etapas Bronze, Silver y Gold se ejecutaron en AWS Glue con `computo=glue_small`, `mes=2024-01` y `limite=todos`. Las ejecuciones corregidas de Silver y Gold finalizaron exitosamente.

La prueba de configuración con `limite=1000` está cubierta por pruebas automatizadas, pero no se confirmó una ejecución real de Glue con ese límite.
