# Informe de seguridad

**UNISABANA-DeVops-JavierJimenez · Javier David Jiménez Plata**

**Universidad de La Sabana · 6 de diciembre de 2026**

## Auditoría de dependencias

La [primera ejecución de GitHub Actions](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47694961866) aprobó la compilación y las pruebas, y falló en auditoría de dependencias. npm contabilizó cuatro paquetes afectados, distribuidos en un crítico, un alto y dos moderados. El umbral del pipeline impide continuar con un hallazgo alto o crítico.

| Dependencia | Resultado inicial | Tratamiento |
| --- | --- | --- |
| `cross-spawn` | Crítico. Herramienta transitiva de desarrollo con avisos de inyección de comandos en Windows. | Actualizar la resolución a una versión corregida y volver a ejecutar lint y pruebas. [GHSA-ghv9-86vm-4v8m](https://github.com/advisories/GHSA-ghv9-86vm-4v8m), [GHSA-w3gc-668g-rf8f](https://github.com/advisories/GHSA-w3gc-668g-rf8f) |
| `@fastify/static` | Alto. Dependencia directa de la API, usada para los informes de la demo. Los avisos afectan el control de rutas y el manejo de rutas de archivos. | Actualizar el complemento y verificar la suite HTTP con el modo laboratorio. En Kubernetes las rutas de laboratorio quedan deshabilitadas. [GHSA-83w8-p2f5-377r](https://github.com/advisories/GHSA-83w8-p2f5-377r), [GHSA-8pvw-jcv7-9cmj](https://github.com/advisories/GHSA-8pvw-jcv7-9cmj) |
| `glob` y `minimatch` | Moderados. Dependencias transitivas de patrones de rutas. | Actualizar el árbol con las dependencias permitidas por los paquetes padres y contrastar el resultado con el lockfile. [GHSA-c6wh-w8c3-cv3g](https://github.com/advisories/GHSA-c6wh-w8c3-cv3g), [GHSA-c859-jr93-m5j4](https://github.com/advisories/GHSA-c859-jr93-m5j4) |

El lockfile actualizado resolvió `@fastify/static` 11.0.0, `cross-spawn` 7.1.1, `glob` 14.0.7 y las dos ramas afectadas de `minimatch` en 11.0.10. La [ejecución de verificación](https://github.com/javierjimenezdp/UNISABANA-DeVops-JavierJimenez/actions/runs/47695955978) aprobó lint, compilación, las suites de código y diez pruebas HTTP. npm audit reportó **0 paquetes afectados**. Los artefactos originales permiten comparar la [auditoría inicial](../Evidencias-UNISABANA-DeVops-JavierJimenez/npm-audit-inicial.json) y la [auditoría corregida](../Evidencias-UNISABANA-DeVops-JavierJimenez/npm-audit-corregido.json).

## SonarQube y Snyk

Jenkins ejecuta SonarQube sobre `apps` y `packages` e importa LCOV de las pruebas unitarias del núcleo. El Quality Gate condiciona el despliegue. Los JSON archivados por Jenkins informan su decisión, las métricas, los problemas abiertos y los Security Hotspots. Un hotspot requiere revisión contextual para determinar si representa un riesgo.

El análisis de SonarQube Community Build 25.12 para la revisión `b5cc3df` devolvió **Quality Gate OK**, **0 vulnerabilidades**, **0 errores de fiabilidad**, **19 observaciones de mantenibilidad** y **1 hotspot por revisar**. La cobertura que SonarQube calculó sobre todo el código analizado fue **31,1 %**. La cobertura de Vitest en CI corresponde al núcleo y tiene un alcance diferente. [Decisión del Quality Gate](../Evidencias-UNISABANA-DeVops-JavierJimenez/sonar-quality-gate.json) · [Métricas](../Evidencias-UNISABANA-DeVops-JavierJimenez/sonar-measures.json) · [Observaciones](../Evidencias-UNISABANA-DeVops-JavierJimenez/sonar-issues.json)

El hotspot de probabilidad media está en la validación del correo del dominio. La comprobación de longitud se ejecuta después de la expresión regular. Se recomienda validar primero el límite de 254 caracteres, evaluar un analizador de formato de costo lineal y verificar entradas límite. La API aplica además un límite al cuerpo HTTP. Se recomienda extender la cobertura de SonarQube a los flujos de la API y del simulador, y simplificar las funciones con mayor complejidad señaladas en el informe. [Hotspot y ubicación](../Evidencias-UNISABANA-DeVops-JavierJimenez/sonar-hotspots.json)

Snyk Open Source está integrado en GitHub Actions para el árbol de npm de aplicación y desarrollo. Su ejecución está pendiente de `SNYK_TOKEN`. El reporte de npm y la evidencia de SonarQube reflejan los resultados de sus propios controles.

## Seguimiento

Revisar los avisos de dependencias con cada actualización del lockfile, replicar las pruebas de API al actualizar Fastify y documentar la decisión de cada hotspot. Limitar el acceso a Jenkins, SonarQube y Grafana a los operadores del laboratorio. Para ampliar el alcance, incorporar análisis de imágenes y cobertura de rutas de la API en el mismo SHA.
