# UNISABANA-DeVops-JavierJimenez

**Javier David Jiménez Plata** · Universidad de La Sabana · Actividad 1

Laboratorio CI/CD, seguridad y monitoreo de una aplicación web de notificaciones. El código reutiliza la interfaz React, la API TypeScript y el simulador de NotifyQA.

**[Entrega de la Actividad 1 · Evidencias, rúbrica y paso a paso con imágenes](Evidencias-UNISABANA-DeVops-JavierJimenez/README.md)**

```mermaid
flowchart LR
  G[GitHub] --> A[GitHub Actions]
  A --> C[Compilar, probar y auditar dependencias]
  C --> J[Jenkins verifica el SHA de main]
  J --> S[SonarQube Quality Gate]
  S --> D[Construcción y despliegue Helm]
  D --> K[Kubernetes]
  K --> P[Prometheus]
  P --> F[Grafana y alertas]
```

| Recurso | Contenido |
| --- | --- |
| [Documento técnico](docs/documentacion-tecnica.md) | Flujo, justificación, operación y reflexión |
| [Informe de seguridad](docs/informe-seguridad.md) | Resultados, hallazgos y acciones |
| [Resultados del análisis de SonarQube](Evidencias-UNISABANA-DeVops-JavierJimenez/README.md#resultados-del-análisis-de-sonarqube) | Quality Gate, métricas y hotspot registrado |
| [Evidencias](Evidencias-UNISABANA-DeVops-JavierJimenez/README.md) | Recorrido fotográfico, ejecuciones y monitoreo |
| [Integración continua](.github/workflows/ci.yml) | Compilación, pruebas, cobertura y auditoría |
| [Entrega continua](Jenkinsfile) | Validación de CI, SonarQube y publicación en Kubernetes |
| [Despliegue](deploy) | Chart Helm de la aplicación |
| [Monitoreo](monitoring) | Prometheus, Grafana y alertas |

Para ejecutar la aplicación sin Kubernetes, instale Node.js 24.18.0 y ejecute `npm ci --no-audit` y `npm run dev`. La interfaz queda en [localhost:4310](http://127.0.0.1:4310).
