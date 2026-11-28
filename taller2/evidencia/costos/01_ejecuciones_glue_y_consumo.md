# Evidencia de costos – Ejecuciones AWS Glue

**Fecha:** 28 de noviembre de 2026  
**Región:** us-east-2  
**Job:** `bigdata-small`  
**Tipo de trabajador:** G.1X  
**Cantidad de trabajadores:** 2 DPUs

## Ejecuciones exitosas corregidas

| Etapa | Estado | Duración aproximada | Capacidad |
|---|---|---:|---:|
| Silver | SUCCEEDED | 4 min 51 s | 2 DPUs G.1X |
| Gold | SUCCEEDED | 2 min 19 s | 2 DPUs G.1X |

## Observaciones

- Las dos ejecuciones finalizaron exitosamente.
- Se utilizó capacidad de 2 DPUs G.1X.
- Los tiempos corresponden a la duración de las ejecuciones mostrada en AWS Glue.
- Estos datos permiten documentar el consumo de capacidad y el tiempo de procesamiento, pero no representan un valor monetario facturado.
- No se dispone aquí de una liquidación de costos en dólares ni de un reporte de facturación de AWS.

## Control de recursos

Al finalizar el trabajo se debe verificar que no queden ejecuciones activas de Glue y mantener detenidos los servicios que no se necesiten. SageMaker Code Editor debe permanecer activo mientras se necesite para guardar o consultar los archivos del proyecto.
