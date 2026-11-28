# 02 – Reporte de costos AWS – Noviembre 2026

**Fecha de consulta:** 28 de noviembre de 2026  
**Fuente:** AWS Billing and Cost Management  
**Periodo:** 1 al 28 de noviembre de 2026

## 1. Resumen de costos

| Indicador | Resultado |
|---|---:|
| Costo acumulado del mes | USD 6,33 |
| Costo del mes anterior para el mismo periodo | USD 0,00 |
| Presupuestos activos | 2 |
| Estado de presupuestos | OK |
| Anomalías detectadas | 2 |
| Impacto de anomalías | USD 0,06 |
| Costo previsto del mes | No disponible |

## 2. Servicios identificados

El panel de AWS presenta el desglose de costos por servicio, incluyendo:

- Amazon SageMaker.
- Amazon Elastic Compute Cloud (EC2).
- AWS Secrets Manager.
- EC2 – Other.
- AWS Glue.
- Otros servicios.

El panel consultado no proporciona en la información capturada los valores individuales de cada servicio.

## 3. Seguimiento y control

Durante el desarrollo del taller se ejecutaron procesos en AWS Glue para las capas Bronze, Silver y Gold. Las ejecuciones corregidas de Silver y Gold finalizaron exitosamente.

Al cierre de la actividad, la revisión de recursos mostró:

- Airflow: detenido.
- Snowflake: suspendido.
- Glue: sin ejecuciones activas reportadas.
- SageMaker Code Editor: pendiente de detención al finalizar el trabajo.

## 4. Conclusión

El costo acumulado reportado por AWS para el periodo del 1 al 28 de noviembre de 2026 fue de USD 6,33. Los dos presupuestos configurados aparecían en estado OK.

Se identificaron dos anomalías de costos con un impacto conjunto de USD 0,06. Se recomienda continuar monitoreando el consumo de los servicios y detener los recursos que no se encuentren en uso.

**Nota:** El valor reportado corresponde al consumo acumulado de la cuenta AWS y no debe interpretarse como el costo exclusivo del Taller 2.

<img width="1032" height="297" alt="image" src="https://github.com/user-attachments/assets/42822e05-be0d-45e2-97e2-03e1bc759cee" />
