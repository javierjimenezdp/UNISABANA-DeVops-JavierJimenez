# UNISABANA-DeVops-JavierJimenez

**Actividad 1 · Laboratorio técnico**

**Javier David Jiménez Plata · Universidad de La Sabana**

## Flujo CI/CD

1. GitHub Actions ejecuta lint, pruebas unitarias, de integración y arquitectura, cobertura, compilación y pruebas HTTP en pull requests y pushes a main. npm audit verifica el árbol completo del lockfile. Snyk Open Source complementa el análisis en pushes cuando el secreto del servicio está disponible.
2. Jenkins detecta cambios en main mediante sondeo de Git. Comprueba que el SHA clonado coincide con el remoto y espera la conclusión satisfactoria del workflow ci.yml para ese SHA. Un fallo, cancelación o tiempo de espera detiene el despliegue.
3. Jenkins analiza el código TypeScript y JavaScript con SonarQube Community Build. El escáner incorpora LCOV y espera la decisión del Quality Gate. Jenkins archiva esa decisión, las métricas y los hallazgos en JSON y detiene la entrega si el análisis falla.
4. El pipeline construye dos imágenes de Docker, una para la interfaz y otra para los servicios. Las etiqueta con el SHA completo y las copia al clúster kind. Helm despliega la web, la API y el simulador, verifica las sondas y ejecuta un Job de comprobación. Si falla una actualización, Helm revierte los recursos de la aplicación.
5. Prometheus recopila CPU y memoria de cAdvisor y disponibilidad y reinicios de kube-state-metrics. Grafana presenta los datos del namespace de la aplicación y el recuento de alertas activas.

## Herramientas y decisiones

| Herramienta | Uso y justificación |
| --- | --- |
| GitHub Actions | Ejecuta controles tempranos y vincula resultados y artefactos con el SHA que los produjo. |
| Jenkins | Ejecuta la entrega junto al clúster local y conserva el historial y los resultados de cada intento. |
| SonarQube | Aplica análisis estático y una puerta de calidad antes de producir imágenes de despliegue. |
| Snyk Open Source y npm audit | Consultan avisos de dependencias directas y transitivas. npm audit también se ejecuta en pull requests externos con permisos de lectura. |
| Kubernetes, kind y Helm | Mantienen sondas, límites y revisiones de la aplicación en un entorno reproducible. |
| Prometheus y Grafana | Permiten relacionar disponibilidad y reinicios con CPU y memoria usando señales del clúster. |

La API y el simulador mantienen una réplica y usan volúmenes persistentes para SQLite. La estrategia Recreate evita que dos revisiones escriban a la vez en un mismo archivo y admite una interrupción breve en la actualización. La reversión de Helm abarca recursos de Kubernetes. Cualquier migración de datos requeriría su propia estrategia de reversión y copia de seguridad. Jenkins usa Docker y acceso administrativo únicamente en el clúster kind dedicado. Un entorno compartido requeriría un agente con permisos limitados, una identidad de despliegue específica y un registro privado.

## Puesta en marcha

Se requieren Docker con contenedores Linux, kind 0.29.0, Helm 3.18.6, kubectl compatible con Kubernetes 1.33 y PowerShell. Ejecute desde la raíz del repositorio.

```powershell
New-Item -ItemType Directory -Force .local | Out-Null
kind create cluster --name unisabana-devops-javierjimenez --kubeconfig .local/kubeconfig --wait 180s
./scripts/configurar-sonarqube.ps1
./scripts/instalar-monitoreo.ps1
docker compose -f jenkins/compose.yaml up -d --build
```

En [Jenkins](http://127.0.0.1:8088/job/UNISABANA-DeVops-JavierJimenez/), ingrese como `laboratorio` con la contraseña generada en `.local/jenkins-admin` y ejecute **Build Now** la primera vez. El primer build registra el sondeo periódico. [SonarQube](http://127.0.0.1:9000) usa el usuario `admin` y la contraseña generada en `.local/sonar-admin`. Git excluye el directorio `.local` y sus credenciales.

Para habilitar Snyk, registre `SNYK_TOKEN` como secreto de Actions en el repositorio. El artefacto de dependencias indica si el secreto está pendiente. Con el token disponible, un fallo del escáner o un hallazgo alto o crítico bloquea CI. En un entorno compartido, configure la protección de main para requerir los dos jobs antes de integrar cambios.

Abra los reenvíos en terminales separadas.

```powershell
kubectl --kubeconfig .local/kubeconfig -n unisabana-devops-javierjimenez port-forward svc/web 4310:8080
kubectl --kubeconfig .local/kubeconfig -n unisabana-monitoreo port-forward svc/unisabana-monitoreo-grafana 3000:80
```

La [aplicación](http://127.0.0.1:4310) y el [dashboard](http://127.0.0.1:3000/d/unisabana-devops-javierjimenez) quedan accesibles desde el equipo del laboratorio. El usuario de Grafana es `admin` y la contraseña se obtiene del Secret `unisabana-monitoreo-grafana`, clave `admin-password`. Las dos reglas de la aplicación detectan réplicas no disponibles durante dos minutos y tres o más reinicios en diez minutos si la condición persiste por un minuto. Prometheus evalúa las reglas y Alertmanager recibe el estado. Grafana presenta el recuento de alertas activas. La configuración de laboratorio usa el receptor local del chart.

```powershell
$clave = kubectl --kubeconfig .local/kubeconfig -n unisabana-monitoreo get secret unisabana-monitoreo-grafana -o 'jsonpath={.data.admin-password}'
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($clave))
```

La [verificación aislada](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/workflows/validar-entrega.yml) levanta esos mismos servicios en un runner temporal de GitHub. Invoca el job real de Jenkins y guarda los registros, las pruebas de Kubernetes y las capturas como artefacto de la ejecución. Al finalizar el runner se apaga. La modalidad local mantiene disponibles la aplicación y Grafana mientras Docker y los reenvíos sigan activos.

## Evidencia y reflexión

El [índice de evidencias](../Evidencias-UNISABANA-DeVops-JavierJimenez/README.md) recoge las ejecuciones y las métricas. El [informe de seguridad](informe-seguridad.md) expone el alcance del análisis y las correcciones.

Durante la validación, el servicio Kubernetes llamado `api` inyectó `API_PORT` en formato TCP y la aplicación rechazó ese valor. El chart deshabilita ahora los enlaces de servicio por variables de entorno, usa el DNS de Kubernetes y declara el puerto y la dirección de escucha. Helm retiró el primer intento fallido. En el entorno local, la revisión recuperada dejó los tres despliegues con una réplica disponible y las cinco comprobaciones HTTP en 200. Prometheus registró la alerta de reinicios frecuentes durante la recuperación. [Diagnóstico del pipeline](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47697904247) · [Prueba de humo](../Evidencias-UNISABANA-DeVops-JavierJimenez/smoke-local.txt) · [Reglas evaluadas](../Evidencias-UNISABANA-DeVops-JavierJimenez/prometheus-reglas.json)

La verificación del SHA elimina una comprobación manual fácil de omitir durante una entrega urgente. En la primera ejecución, el control de dependencias detuvo una revisión que ya había compilado. Eso muestra cómo un control temprano evita invertir tiempo en la construcción de imágenes de una revisión rechazada. La reversión de Helm acota el trabajo de recuperación ante una actualización que no supera las sondas o la prueba de humo. Las gráficas de CPU y memoria ayudan a interpretar si una caída de disponibilidad coincide con presión de recursos o con reinicios de un contenedor.

Para evaluar la eficiencia de futuras entregas, mediría el tiempo desde el push hasta la disponibilidad, el porcentaje de despliegues fallidos y el tiempo de recuperación. Separaría la espera de CI, el análisis estático, la construcción de imágenes y el rollout. Esa distinción permitiría valorar si compensa reutilizar la cobertura por SHA, mejorar la caché de Docker o ajustar las sondas.

[API de GitHub Actions](https://docs.github.com/en/rest/actions/workflow-runs) · [Quality Gate de SonarQube](https://docs.sonarsource.com/sonarqube-community-build/analyzing-source-code/ci-integration/overview) · [Snyk CLI](https://docs.snyk.io/developer-tools/snyk-cli/commands/test) · [kube-prometheus-stack](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack)
