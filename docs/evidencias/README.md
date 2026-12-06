# Evidencias de UNISABANA-DeVops-JavierJimenez

| Criterio | Registro |
| --- | --- |
| GitHub Actions | [Ejecución inicial bloqueada por auditoría](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47694961866) · [Ejecución aprobada después de la corrección](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47695955978) · [CI de la revisión desplegada por Jenkins](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47698759991) |
| Jenkins y Kubernetes | [Verificación completa aprobada](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47699624432) · [Consola de Jenkins](jenkins-consola.txt) · [Recursos desplegados](kubernetes.txt) · [Prueba de humo](smoke.txt) |
| Seguridad | [Informe de hallazgos y remediación](../informe-seguridad.md) |
| Kubernetes local | [Estado de despliegues y volúmenes](kubernetes-local.txt) · [Prueba de humo](smoke-local.txt) · [Notificación aceptada por el simulador](notificacion-local.json) |
| Prometheus | [Evaluación de las reglas](prometheus-reglas.json) |

![Primera ejecución con el control de seguridad bloqueado](01-ci-bloqueo-seguridad.png)

![Ejecución de GitHub Actions aprobada tras actualizar las dependencias](02-ci-correcto.png)

## Entrega continua

Jenkins #1 verificó CI para `cf63f59`, aprobó el Quality Gate y construyó las dos imágenes. Helm instaló los tres componentes en Kubernetes y la prueba de humo devolvió HTTP 200 en las cinco comprobaciones. Los registros de SonarQube se conservaron en JSON.

![Consola de Jenkins ejecutando el pipeline de entrega](jenkins-ci-cd.png)

![Resultado exitoso de Jenkins y artefactos de la verificación](jenkins-resultado.png)

## Grafana local

El dashboard presentó CPU, memoria, estado y reinicios por pod. Las tres réplicas estaban disponibles cuando se tomó la captura. El recuento de alertas conservaba el evento de reinicios de la API en la ventana de evaluación.

![Dashboard de Grafana con métricas reales y una alerta activa durante la recuperación](04-grafana-metricas.png)

![Dashboard del proyecto con las réplicas activas y la alerta destacada](05-grafana-operativo.png)

La ejecución de Jenkins en el clúster temporal también dejó las tres réplicas en servicio y mostró cero alertas activas al completar la prueba. [Dashboard del clúster temporal](grafana-dashboard.png)
