---
title: Versiones de compatibilidad
description: Cómo configurar las "versiones de compatibilidad" para desacoplar los cambios de comportamiento de las versiones.
weight: 36
keywords: [profiles,install,helm]
owner: istio/wg-environments-maintainers
test: n/a
---

Con cada nueva versión de Istio, puede haber algunos cambios de comportamiento intencionales.
Pueden servir para mejorar la seguridad, corregir un comportamiento incorrecto o mejorar Istio para los usuarios de alguna otra forma.
Por lo general, este tipo de cambios solo afecta a casos límite.

Aunque son beneficiosos a largo plazo, cada cambio de comportamiento introduce un riesgo durante las actualizaciones.
Históricamente, al actualizar, los usuarios debían leer las notas de la versión en busca de cambios de comportamiento y determinar si les afectaban; esto puede ser tedioso y propenso a errores.

Las versiones de compatibilidad ofrecen a los usuarios una opción adicional, que permite desacoplar las versiones de los cambios de comportamiento.
Por ejemplo, puedes instalar Istio {{< istio_version >}}, pero configurarlo para que se comporte como {{< istio_previous_version >}}.

## Usar versiones de compatibilidad {#using-compatibility-versions}

Para usar una versión de compatibilidad, simplemente establece el campo `compatibilityVersion`.

{{< tabset category-name="install" >}}
{{< tab name="IstioOperator" category-value="iop" >}}

{{< text shell >}}
$ istioctl install --set values.compatibilityVersion={{< istio_previous_version >}}
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

{{< text shell >}}
$ helm install ... --set compatibilityVersion={{< istio_previous_version >}}
{{< /text >}}

{{< /tab >}}
{{< /tabset >}}

## ¿Cuándo debo usar versiones de compatibilidad? {#when-should-i-use-compatibility-versions}

Las versiones de compatibilidad solo deben usarse como medida temporal cuando existe una incompatibilidad entre versiones. Deberías planificar la migración al nuevo comportamiento tan pronto como sea posible.

Las versiones de compatibilidad correspondientes a una versión se eliminarán, y dejarán de tener soporte, cuando la versión a la que hacen referencia llegue al final de su vida útil. Consulta la [tabla actual del estado de soporte de las versiones de Istio](/es/docs/releases/supported-releases/#support-status-of-istio-releases) para conocer el estado de versiones específicas.

Para ayudar a detectar si se debe usar una versión de compatibilidad, puedes usar `istioctl x precheck` con el flag `--from-version`.
Por ejemplo, si estás actualizando desde la versión {{< istio_previous_version >}}:

{{< text shell >}}
$ istioctl x precheck --from-version {{< istio_previous_version >}}
Warning [IST0168] (DestinationRule default/tls) The configuration "ENABLE_AUTO_SNI" changed in release 1.20: previously, no SNI would be set; now it will be automatically set. Or, install with `--set compatibilityVersion=1.20` to retain the old default.
Error: Issues found when checking the cluster. Istio may not be safe to install or upgrade.
See https://istio.io/v1.21/docs/reference/config/analysis for more information about causes and resolutions.
{{< /text >}}
