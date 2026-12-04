---
title: Grafana
description: Información sobre cómo integrarse con Grafana para configurar dashboards de Istio.
weight: 27
keywords: [integration,grafana]
owner: istio/wg-environments-maintainers
test: no
---

[Grafana](https://grafana.com/) es una solución de monitoreo de código abierto que se puede
usar para configurar dashboards para Istio. Puedes usar Grafana para monitorear el estado
de Istio y de las aplicaciones dentro del service mesh.

## Configuración {#configuration}

Aunque puedes crear tus propios dashboards, Istio ofrece un conjunto de dashboards preconfigurados
con todas las métricas más importantes del mesh y del control plane.

* [Mesh Dashboard](https://grafana.com/grafana/dashboards/7639) proporciona una visión general de todos los servicios del mesh.
* [Service Dashboard](https://grafana.com/grafana/dashboards/7636) proporciona un desglose detallado de las métricas de un servicio.
* [Workload Dashboard](https://grafana.com/grafana/dashboards/7630) proporciona un desglose detallado de las métricas de un workload.
* [Performance Dashboard](https://grafana.com/grafana/dashboards/11829) monitorea el uso de recursos del mesh.
* [Control Plane Dashboard](https://grafana.com/grafana/dashboards/7645) monitorea el estado y el rendimiento del control plane.
* [WASM Extension Dashboard](https://grafana.com/grafana/dashboards/13277) proporciona una visión general del estado de ejecución y de carga de las extensiones WebAssembly en todo el mesh.
* [Ztunnel Dashboard](https://grafana.com/grafana/dashboards/21306) monitorea el componente ztunnel que se usa en el modo ambient de Istio.

Hay varias formas de configurar Grafana para usar estos dashboards:

### Opción 1: Inicio rápido {#option-1-quick-start}

Istio proporciona una instalación de ejemplo básica para poner en marcha Grafana rápidamente,
con todos los dashboards de Istio ya instalados:

{{< text bash >}}
$ kubectl apply -f {{< github_file >}}/samples/addons/grafana.yaml
{{< /text >}}

Esto desplegará Grafana en tu clúster. Está pensado solo para demostraciones
y no está ajustado para rendimiento ni seguridad.

### Opción 2: Importar desde `grafana.com` a un despliegue existente {#option-2-import-from-grafanacom-into-an-existing-deployment}

Para importar rápidamente los dashboards de Istio a una instancia existente de Grafana, puedes usar el
[botón **Import** de la interfaz de Grafana](https://grafana.com/docs/grafana/latest/reference/export_import/#importing-a-dashboard)
para agregar los enlaces de los dashboards anteriores. Al importar los dashboards, ten en cuenta que debes seleccionar una fuente de datos de Prometheus.

También puedes usar un script para importar todos los dashboards a la vez. Por ejemplo:

{{< text bash >}}
$ # Address of Grafana
$ GRAFANA_HOST="http://localhost:3000"
$ # Login credentials, if authentication is used
$ GRAFANA_CRED="USER:PASSWORD"
$ # The name of the Prometheus data source to use
$ GRAFANA_DATASOURCE="Prometheus"
$ # The version of Istio to deploy
$ VERSION={{< istio_full_version >}}
$ # Import all Istio dashboards
$ for DASHBOARD in 7639 11829 7636 7630 7645 13277 21306; do
$     REVISION="$(curl -s https://grafana.com/api/dashboards/${DASHBOARD}/revisions -s | jq ".items[] | select(.description | contains(\"${VERSION}\")) | .revision" | tail -n 1)"
$     curl -s https://grafana.com/api/dashboards/${DASHBOARD}/revisions/${REVISION}/download > /tmp/dashboard.json
$     echo "Importing $(cat /tmp/dashboard.json | jq -r '.title') (revision ${REVISION}, id ${DASHBOARD})..."
$     curl -s -k -u "$GRAFANA_CRED" -XPOST \
$         -H "Accept: application/json" \
$         -H "Content-Type: application/json" \
$         -d "{\"dashboard\":$(cat /tmp/dashboard.json),\"overwrite\":true, \
$             \"inputs\":[{\"name\":\"DS_PROMETHEUS\",\"type\":\"datasource\", \
$             \"pluginId\":\"prometheus\",\"value\":\"$GRAFANA_DATASOURCE\"}]}" \
$         $GRAFANA_HOST/api/dashboards/import
$     echo -e "\nDone\n"
$ done
{{< /text >}}

{{< tip >}}
Se crea una nueva revisión de los dashboards para cada versión de Istio. Para garantizar la compatibilidad,
se recomienda seleccionar la revisión adecuada para la versión de Istio que estás desplegando.
{{< /tip >}}

### Opción 3: Métodos específicos de la implementación {#option-3-implementation-specific-methods}

Grafana se puede instalar y configurar mediante otros métodos. Para importar los dashboards de Istio,
consulta la documentación del método de instalación. Por ejemplo:

* Documentación oficial sobre el [aprovisionamiento de Grafana](https://grafana.com/docs/grafana/latest/administration/provisioning/#dashboards).
* [Importar dashboards](https://github.com/grafana/helm-charts/tree/main/charts/grafana#import-dashboards) para el chart de Helm `stable/grafana`.
