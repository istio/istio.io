---
title: IBM Cloud
description: Instrucciones para configurar un clúster de IBM Cloud para Istio.
weight: 25
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/ibm/
    - /docs/setup/kubernetes/platform-setup/ibm/
keywords: [platform-setup,ibm,iks]
owner: istio/wg-environments-maintainers
test: no
---

Sigue estas instrucciones para preparar un clúster para Istio usando
[IBM Cloud Kubernetes Service](https://cloud.ibm.com/docs/containers?topic=containers-getting-started).

{{< tip >}}
IBM ofrece un complemento de {{< gloss >}}control plane gestionado{{< /gloss >}} para IBM Cloud Kubernetes Service,
que puedes usar en lugar de instalar Istio manualmente.
Consulta [Istio on IBM Cloud Kubernetes Service](https://cloud.ibm.com/docs/containers?topic=containers-istio)
para ver detalles e instrucciones.
{{< /tip >}}

Para preparar un clúster antes de instalar Istio manualmente, procede de la siguiente manera:

1.  [Instala la CLI de IBM Cloud, el plug-in de IBM Cloud Kubernetes Service y la CLI de Kubernetes](https://cloud.ibm.com/docs/containers?topic=containers-cs_cli_install).

1.  Crea un clúster de Kubernetes estándar con el siguiente comando.
    Reemplaza `<cluster-name>` por el nombre que quieras usar para tu clúster y `<zone-name>` por el nombre de una
    zona disponible.

    {{< tip >}}
    Puedes ver tus zonas disponibles ejecutando `ibmcloud ks zones --provider classic`.
    La [guía de referencia de ubicaciones](https://cloud.ibm.com/docs/containers?topic=containers-regions-and-zones) de IBM Cloud Kubernetes Service
    describe las zonas disponibles y cómo especificarlas.
    {{< /tip >}}

    {{< text bash >}}
    $ ibmcloud ks cluster create classic --zone <zone-name> --machine-type b3c.4x16 \
      --workers 3 --name <cluster-name>
    {{< /text >}}

    {{< tip >}}
    Si ya tienes una VLAN privada o pública, debes especificarlas en el comando anterior
    con las opciones `--private-vlan` y `--public-vlan`. De lo contrario, se crearán automáticamente.
    Puedes ver tus VLAN disponibles ejecutando `ibmcloud ks vlans --zone <zone-name>`.
    {{< /tip >}}

1.  Ejecuta el siguiente comando para descargar la configuración de tu clúster.

    {{< text bash >}}
    $ ibmcloud ks cluster config --cluster <cluster-name>
    {{< /text >}}

    {{< warning >}}
    Asegúrate de usar la versión de la CLI `kubectl` que coincida con la versión de Kubernetes de tu clúster.
    {{< /warning >}}
