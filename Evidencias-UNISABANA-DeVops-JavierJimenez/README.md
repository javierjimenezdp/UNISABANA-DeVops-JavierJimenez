# Evidencias de la Actividad 1

**UNISABANA-DeVops-JavierJimenez** · Javier David Jiménez Plata · Universidad de La Sabana

Esta carpeta reúne el recorrido fotográfico, las capturas de las ejecuciones y los registros que respaldan cada resultado. Los enlaces del primer cuadro llevan directamente a los entregables.

| Entregable | Dónde consultarlo |
| --- | --- |
| Repositorio y código fuente | [Repositorio](../) · [Aplicaciones web, API y simulador](../apps) · [Paquetes compartidos](../packages) · [Pruebas](../tests) |
| CI y CD | [Workflow de GitHub Actions](../.github/workflows/ci.yml) · [Jenkinsfile](../Jenkinsfile) · [Configuración de Jenkins](../jenkins) |
| Despliegue en Kubernetes | [Chart Helm y configuración](../deploy) · [Plantillas de Kubernetes](../deploy/templates) |
| Seguridad y monitoreo | [Configuración de SonarQube](../sonar-project.properties) · [Configuración de Prometheus y Grafana](../monitoring) |
| Capturas y resultados | [Paso a paso con imágenes](#paso-a-paso-con-imágenes) · [Carpeta de capturas adicionales](paso-a-paso) |
| Informe y documentación | [Informe de seguridad](../docs/informe-seguridad.md) · [Documento técnico en Markdown](../docs/documentacion-tecnica.md) |

## Paso a paso con imágenes

### 1. Código fuente en GitHub

La carpeta `apps` contiene la interfaz web, la API y el simulador de NotifyQA. La lógica de dominio y los componentes compartidos están en `packages`. [Aplicaciones](../apps) · [Paquetes](../packages)

![Carpeta apps en GitHub con la API, el simulador y la interfaz web](paso-a-paso/01-codigo-fuente.png)

### 2. Integración continua con GitHub Actions

`ci.yml` instala dependencias, ejecuta lint, pruebas y compilación, y publica la cobertura y la auditoría. La primera ejecución bloqueó el pipeline debido a hallazgos en las dependencias. Tras actualizar el lockfile, la auditoría quedó en cero paquetes afectados y GitHub Actions aprobó el commit desplegado. [Configuración de CI](../.github/workflows/ci.yml) · [Captura de la configuración](paso-a-paso/02-ci-configuracion.png) · [Bloqueo inicial](01-ci-bloqueo-seguridad.png) · [Ejecución aprobada](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47700230886)

![GitHub Actions con las verificaciones del commit b5cc3df aprobadas](paso-a-paso/07-ci-verificado.png)

![GitHub Actions ejecutando la compilación, las pruebas y la auditoría](paso-a-paso/14-ci-en-ejecucion.png)

[Ejecución capturada mientras estaba en progreso](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47701778453)

### 3. Entrega continua con Jenkins

Jenkins verificó que CI hubiese aprobado la misma revisión, ejecutó SonarQube, construyó dos imágenes y desplegó la aplicación con Helm. La consola muestra la ejecución y la pantalla de resultado confirma `SUCCESS` y los artefactos archivados. [Jenkinsfile](../Jenkinsfile) · [Captura de la configuración](paso-a-paso/03-cd-configuracion.png) · [Consola completa](jenkins-consola.txt) · [Verificación de entrega aprobada](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47700231391)

![Consola de Jenkins durante las etapas de la entrega](jenkins-ci-cd.png)

![Resultado exitoso de Jenkins y artefactos del despliegue](jenkins-resultado.png)

### 4. Despliegue y comprobaciones en Kubernetes

Helm desplegó la web, la API y el simulador. Los tres componentes alcanzaron una réplica disponible. Las cinco comprobaciones HTTP devolvieron 200 y el simulador aceptó una notificación de prueba. [Chart y plantillas](../deploy) · [Captura del chart](paso-a-paso/04-kubernetes-configuracion.png) · [Recursos del clúster temporal](kubernetes.txt) · [Prueba de humo de Jenkins](smoke.txt) · [Notificación de prueba](notificacion-local.json) · [Captura de la aplicación](paso-a-paso/10-aplicacion-local.png)

![Salida de kubectl con los componentes listos y cinco comprobaciones HTTP 200](paso-a-paso/11-kubernetes-operativo.png)

### 5. Seguridad y recomendaciones

SonarQube devolvió `Quality Gate OK`, cero vulnerabilidades y un hotspot por revisar. El informe documenta los avisos de dependencias que bloqueaban CI, las actualizaciones aplicadas y las recomendaciones para el hotspot. Snyk quedó configurado y su ejecución requiere el secreto `SNYK_TOKEN`. [Configuración de SonarQube](../sonar-project.properties) · [Captura de la configuración](paso-a-paso/05-seguridad-configuracion.png) · [Captura del informe](paso-a-paso/09-informe-seguridad.png) · [Informe de seguridad](../docs/informe-seguridad.md) · [Quality Gate](sonar-quality-gate.json) · [Métricas](sonar-measures.json) · [Hotspots](sonar-hotspots.json) · [Auditoría inicial](npm-audit-inicial.json) · [Auditoría corregida](npm-audit-corregido.json)

![Resumen visual de los resultados reales exportados por SonarQube](paso-a-paso/12-sonarqube-resultados.png)

### 6. Dashboard activo y alertas

Prometheus recolecta las métricas de Kubernetes y Grafana muestra CPU, memoria, pods listos, reinicios y réplicas disponibles. Durante la corrección del arranque de la API se observó una alerta real por reinicios. El dashboard del clúster temporal registró las tres réplicas disponibles y cero alertas activas al concluir la prueba. [Configuración y dashboard](../monitoring) · [Captura de la configuración](paso-a-paso/06-monitoreo-configuracion.png) · [Reglas evaluadas por Prometheus](prometheus-reglas.json) · [Dashboard del clúster temporal](grafana-dashboard.png) · [Grafana en el equipo del laboratorio](http://127.0.0.1:3000/d/unisabana-devops-javierjimenez)

![Grafana con métricas de Kubernetes y una alerta real durante la recuperación](05-grafana-operativo.png)

### 7. Documento técnico y reflexión

El documento explica el flujo CI/CD, la justificación de las herramientas, la operación del laboratorio, las evidencias, el control de cambios y la reflexión sobre eficiencia operativa. [Documento técnico](../docs/documentacion-tecnica.md)

![Documento técnico con la descripción del flujo CI/CD y las decisiones del laboratorio](paso-a-paso/13-documento-tecnico.png)

## Correspondencia con la rúbrica

| Criterio | Evidencia que permite comprobarlo |
| --- | --- |
| Pipeline completo, funcional y automatizado | [CI aprobada](paso-a-paso/07-ci-verificado.png) · [Jenkins exitoso](jenkins-resultado.png) · [Verificación integral](paso-a-paso/08-cd-verificado.png) |
| Integración completa con análisis y recomendaciones | [Resultados de SonarQube](paso-a-paso/12-sonarqube-resultados.png) · [Informe con hallazgos y mejoras](../docs/informe-seguridad.md) |
| Dashboard completo y conexión con las métricas | [Grafana con CPU, memoria y pods](05-grafana-operativo.png) · [Configuración versionada](../monitoring) · [Reglas evaluadas](prometheus-reglas.json). La imagen complementaria menciona «Dashboard incompleto o sin conexión clara»; las evidencias muestran la conexión operativa entre Kubernetes, Prometheus y Grafana. |
| Documentación clara, estructurada y con reflexión | [Documento técnico](../docs/documentacion-tecnica.md) · [Captura de la documentación](paso-a-paso/13-documento-tecnico.png) |
| Repositorio completo con código, configuraciones y evidencias | [Código fuente](paso-a-paso/01-codigo-fuente.png) · [Repositorio](../) · [Capturas paso a paso](paso-a-paso) |

[Imagen de la rúbrica de la Actividad 1](rubrica-de-evaluacion-actividad-1.png) · [Imagen complementaria aportada](rubrica-criterios-complementarios.png)

![Imagen complementaria de los criterios de evaluación aportada para la entrega](rubrica-criterios-complementarios.png)
