---
title: Prometheus
description: Cómo integrarse con Prometheus.
weight: 30
keywords: [integration,prometheus]
owner: istio/wg-environments-maintainers
test: n/a
---

[Prometheus](https://prometheus.io/) es un sistema de monitoreo y una base de datos de series temporales de código abierto.
Puedes usar Prometheus con Istio para registrar métricas que permiten seguir el estado de Istio y de las
aplicaciones dentro del service mesh. Puedes visualizar las métricas con herramientas como
[Grafana](/es/docs/ops/integrations/grafana/) y [Kiali](/es/docs/tasks/observability/kiali/).

## Instalación {#installation}

### Opción 1: Inicio rápido {#option-1-quick-start}

Istio proporciona una instalación de ejemplo básica para poner en marcha Prometheus rápidamente:

{{< text bash >}}
$ kubectl apply -f {{< github_file >}}/samples/addons/prometheus.yaml
{{< /text >}}

Esto desplegará Prometheus en tu clúster. Está pensado solo para demostraciones y no está ajustado para rendimiento ni seguridad.

{{< warning >}}
Aunque la configuración de inicio rápido es adecuada para clústeres pequeños y para el monitoreo en horizontes de tiempo cortos,
no es adecuada para meshes a gran escala ni para monitorear durante periodos de días o semanas. En particular,
las etiquetas introducidas pueden aumentar la cardinalidad de las métricas, lo que requiere una gran cantidad de almacenamiento. Además, al intentar
identificar tendencias y diferencias en el tráfico a lo largo del tiempo, el acceso a los datos históricos puede ser fundamental.
{{< /warning >}}

### Opción 2: Instalación personalizable {#option-2-customizable-install}

Consulta la [documentación de Prometheus](https://www.prometheus.io/) para empezar
a desplegar Prometheus en tu entorno. Consulta [Configuración](#configuration)
para obtener más información sobre cómo configurar Prometheus para hacer scraping de los despliegues de Istio.

## Configuración {#configuration}

En un mesh de Istio, cada componente expone un endpoint que emite métricas. Prometheus funciona
haciendo scraping de estos endpoints y recopilando los resultados. Esto se configura mediante el
[archivo de configuración de Prometheus](https://prometheus.io/docs/prometheus/latest/configuration/configuration/),
que controla qué endpoints consultar, el puerto y la ruta que se consultan, la configuración de TLS y más.

Para recopilar métricas de todo el mesh, configura Prometheus para hacer scraping de:

1. El control plane (despliegue `istiod`)
1. Los ingress y egress gateways
1. El sidecar de Envoy
1. Las aplicaciones de usuario (si exponen métricas de Prometheus)

Para simplificar la configuración de las métricas, Istio ofrece dos modos de funcionamiento.

### Opción 1: Fusión de métricas {#option-1-metrics-merging}

Para simplificar la configuración, Istio puede controlar el scraping completamente mediante
anotaciones `prometheus.io`. Esto permite que el scraping de Istio funcione sin configuración adicional con
configuraciones estándar, como las que proporcionan los charts de
[Helm `stable/prometheus`](https://github.com/helm/charts/tree/master/stable/prometheus).

{{< tip >}}
Aunque las anotaciones `prometheus.io` no forman parte del núcleo de Prometheus,
se han convertido en el estándar de facto para configurar el scraping.
{{< /tip >}}

Esta opción está habilitada por defecto, pero se puede deshabilitar pasando
`--set meshConfig.enablePrometheusMerge=false` durante la [instalación](/es/docs/setup/install/istioctl/).
Cuando está habilitada, se agregan las anotaciones `prometheus.io` adecuadas a todos los pods del data plane para configurar el scraping.
Si estas anotaciones ya existen, se sobrescribirán. Con esta opción, el sidecar de Envoy
fusionará las métricas de Istio con las métricas de la aplicación. Prometheus hará scraping de las métricas fusionadas en `:15020/stats/prometheus`.

Esta opción expone todas las métricas en texto plano.

Es posible que esta funcionalidad no se ajuste a tus necesidades en las siguientes situaciones:

* Necesitas hacer scraping de métricas usando TLS.
* Tu aplicación expone métricas con los mismos nombres que las métricas de Istio. Por ejemplo,
  las métricas de tu aplicación exponen una métrica `istio_requests_total`.
  Esto puede ocurrir si la propia aplicación ejecuta Envoy.
* Tu despliegue de Prometheus no está configurado para hacer scraping según las anotaciones estándar `prometheus.io`.

Si es necesario, esta funcionalidad se puede deshabilitar por workload agregando la anotación `prometheus.istio.io/merge-metrics: "false"` en un pod.

#### Varios endpoints de métricas por pod {#multiple-metrics-endpoints-per-pod}

{{< tip >}}
Disponible a partir de Istio 1.31.
{{< /tip >}}

Por defecto, la fusión de métricas hace scraping de un único endpoint de la aplicación por pod, tomado de las
anotaciones `prometheus.io/port` y `prometheus.io/path`. Esto no funciona en pods en los que
más de un contenedor expone su propio endpoint de métricas, por ejemplo, un contenedor de aplicación
principal en `:8080/metrics` junto a un exportador sidecar en `:9100/metrics`. Solo se hace scraping del endpoint
indicado por `prometheus.io/port`, por lo que las métricas de cualquier otro contenedor faltan
sin ningún aviso.

La anotación `prometheus.istio.io/scrape-targets` permite que un pod declare más de un endpoint.
El valor es una lista de pares `port:path` separados por comas; si se omite la ruta, se usa `/metrics` por defecto:

{{< text yaml >}}
metadata:
  annotations:
    prometheus.io/scrape: "true"
    prometheus.istio.io/scrape-targets: "8080:/metrics,9100:/metrics"
spec:
  containers:
    - name: app
      # exposes metrics on :8080/metrics
    - name: exporter
      # exposes metrics on :9100/metrics
{{< /text >}}

El pilot-agent hace scraping de todos los targets declarados de forma concurrente y fusiona los resultados en
`:15020/stats/prometheus`, en el orden en que se declaran los targets. Un pod sin esta anotación
mantiene sin cambios el comportamiento existente de un único target.

Algunas limitaciones que debes tener en cuenta:

* Los puertos de los targets no pueden usar un puerto del data plane reservado por Istio (por ejemplo, `15020` o `15090`).
  Estos se rechazan con un error en el momento de la inyección.
* Si dos targets exponen una familia de métricas con el mismo nombre, ambas se incluyen en la salida
  fusionada y Prometheus no podrá analizar la respuesta. Mantén disjuntos los nombres de las métricas de los targets
  entre contenedores.
* La respuesta de cada target está limitada a 10 MiB; un target que devuelve más se descarta de la
  fusión y se contabiliza como un fallo de scraping.
* Si un target no responde, se sigue haciendo scraping de los demás y se fusionan; el fallo se
  registra en `istio_agent_scrape_failures_total{type="application"}`.

### Opción 2: Configuraciones de scraping personalizadas {#option-2-customized-scraping-configurations}

Para configurar una instancia existente de Prometheus para que haga scraping de las estadísticas generadas por Istio, es necesario agregar varios jobs.

* Para hacer scraping de las estadísticas de `Istiod`, se puede agregar el siguiente job de ejemplo, que hace scraping de su puerto `http-monitoring`:

{{< text yaml >}}
- job_name: 'istiod'
  kubernetes_sd_configs:
  - role: endpoints
    namespaces:
      names:
      - istio-system
  relabel_configs:
  - source_labels: [__meta_kubernetes_service_name, __meta_kubernetes_endpoint_port_name]
    action: keep
    regex: istiod;http-monitoring
{{< /text >}}

* Para hacer scraping de las estadísticas de Envoy, incluidos los proxies sidecar y los proxies de gateway,
  se puede agregar el siguiente job, que hace scraping de los puertos que terminan en `-envoy-prom`:

{{< text yaml >}}
    - job_name: 'envoy-stats'
      metrics_path: /stats/prometheus
      kubernetes_sd_configs:
      - role: pod

      relabel_configs:
      - source_labels: [__meta_kubernetes_pod_container_port_name]
        action: keep
        regex: '.*-envoy-prom'
{{< /text >}}

* Para las estadísticas de la aplicación, si [mTLS estricto](/es/docs/tasks/security/authentication/authn-policy/#globally-enabling-istio-mutual-tls-in-strict-mode)
  no está habilitado, tu configuración de scraping existente debería seguir funcionando. De lo contrario,
  Prometheus debe configurarse para [hacer scraping con certificados de Istio](#tls-settings).

#### Configuración de TLS {#tls-settings}

Prometheus hará scraping de las métricas del control plane, del gateway y del sidecar de Envoy en texto plano.
Sin embargo, las métricas de la aplicación seguirán la [política de autenticación de Istio](/es/docs/tasks/security/authentication/authn-policy) que se haya configurado
para el workload.

* Si usas el modo `STRICT`, Prometheus deberá configurarse para hacer scraping con certificados de Istio, como se describe a continuación.
* Si usas el modo `PERMISSIVE`, el workload normalmente acepta TLS y texto plano. Sin embargo, Prometheus no puede enviar la variante especial de TLS que Istio requiere para el modo `PERMISSIVE`. Por lo tanto, *no* debes configurar TLS en Prometheus.
* Si usas el modo `DISABLE`, no se requiere ninguna configuración de TLS para Prometheus.

{{< tip >}}
Ten en cuenta que esto solo se aplica al TLS terminado por Istio. Si tu aplicación gestiona TLS directamente:
* No se admite el modo `STRICT`, ya que Prometheus tendría que enviar dos capas de TLS, algo que no puede hacer.
* Los modos `PERMISSIVE` y `DISABLE` deben configurarse igual que si Istio no estuviera presente.

Consulta [Entender la configuración de TLS](/es/docs/ops/configuration/traffic-management/tls-configuration/) para obtener más información.
{{< /tip >}}

Una forma de proporcionar certificados de Istio a Prometheus es inyectar un sidecar
que rote los certificados SDS y los escriba en un volumen que se pueda compartir con Prometheus.
Sin embargo, el sidecar no debe interceptar las solicitudes de Prometheus, porque el modelo de
acceso directo a endpoints de Prometheus es incompatible con el modelo de proxy sidecar de Istio.

Para lograrlo, configura un montaje de volumen para los certificados en el contenedor del servidor de Prometheus:

{{< text yaml >}}
containers:
  - name: prometheus-server
    ...
    volumeMounts:
      mountPath: /etc/prom-certs/
      name: istio-certs
volumes:
  - emptyDir:
      medium: Memory
    name: istio-certs
{{< /text >}}

Luego agrega las siguientes anotaciones a la plantilla de pod del despliegue de Prometheus
y despliégalo con [inyección de sidecar](/es/docs/setup/additional-setup/sidecar-injection/).
Esto configura el sidecar para que escriba un certificado en el volumen compartido, pero sin configurar la redirección de tráfico:

{{< text yaml >}}
spec:
  template:
    metadata:
      annotations:
        traffic.sidecar.istio.io/includeInboundPorts: ""   # do not intercept any inbound ports
        traffic.sidecar.istio.io/includeOutboundIPRanges: ""  # do not intercept any outbound traffic
        proxy.istio.io/config: |  # configure an env variable `OUTPUT_CERTS` to write certificates to the given folder
          proxyMetadata:
            OUTPUT_CERTS: /etc/istio-output-certs
        sidecar.istio.io/userVolumeMount: '[{"name": "istio-certs", "mountPath": "/etc/istio-output-certs"}]' # mount the shared volume at sidecar proxy
{{< /text >}}

Por último, establece el contexto TLS del job de scraping de la siguiente manera:

{{< text yaml >}}
scheme: https
tls_config:
  ca_file: /etc/prom-certs/root-cert.pem
  cert_file: /etc/prom-certs/cert-chain.pem
  key_file: /etc/prom-certs/key.pem
  insecure_skip_verify: true  # Prometheus does not support Istio security naming, thus skip verifying target pod certificate
{{< /text >}}

## Mejores prácticas {#best-practices}

Para meshes más grandes, una configuración avanzada puede ayudar a escalar Prometheus.
Consulta [Usar Prometheus para el monitoreo a escala de producción](/es/docs/ops/best-practices/observability/#using-prometheus-for-production-scale-monitoring)
para obtener más información.
