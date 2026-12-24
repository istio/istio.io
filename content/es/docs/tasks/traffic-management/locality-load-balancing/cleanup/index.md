---
title: Limpieza
description: Pasos de limpieza para el balanceo de carga por localidad.
weight: 30
keywords: [locality,load balancing]
test: yes
owner: istio/wg-networking-maintainers
---
Ahora que completaste las tareas de balanceo de carga por localidad, hagamos
la limpieza.

## Eliminar los archivos generados {#remove-generated-files}

{{< text bash >}}
$ rm -f sample.yaml helloworld-region*.zone*.yaml
{{< /text >}}

## Eliminar el namespace `sample` {#remove-the-sample-namespace}

{{< text bash >}}
$ for CTX in "$CTX_PRIMARY" "$CTX_R1_Z1" "$CTX_R1_Z2" "$CTX_R2_Z3" "$CTX_R3_Z4"; \
  do \
    kubectl --context="$CTX" delete ns sample --ignore-not-found=true; \
  done
{{< /text >}}

**¡Felicitaciones!** ¡Completaste correctamente la tarea de balanceo de carga por localidad!
