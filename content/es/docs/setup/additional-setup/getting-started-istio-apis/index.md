---
title: Primeros pasos sin la Gateway API
description: Prueba las funciones de Istio con las APIs heredadas de Istio.
weight: 80
keywords: [getting-started, install, bookinfo, quick-start, kubernetes]
owner: istio/wg-environments-maintainers
test: yes
---

Esta guía te permite evaluar Istio rápidamente usando solo sus APIs heredadas. Si quieres usar la Gateway API de Kubernetes, [consulta ese ejemplo](/es/docs/setup/getting-started/).
Si ya conoces
Istio o te interesa instalar otros perfiles de configuración o
[modelos de despliegue](/es/docs/ops/deployment/deployment-models/) avanzados, consulta la entrada
[¿Qué método de instalación de Istio debería usar?](/es/about/faq/#install-method-selection)
de nuestras preguntas frecuentes.

Para seguir estos pasos necesitas un {{< gloss "cluster" >}}clúster{{< /gloss >}} que ejecute una
[versión compatible](/es/docs/releases/supported-releases#support-status-of-istio-releases) de Kubernetes ({{< supported_kubernetes_versions >}}). Puedes usar cualquier plataforma compatible, por
ejemplo [Minikube](https://kubernetes.io/docs/tasks/tools/install-minikube/) u
otras que se indican en las
[instrucciones de configuración específicas de cada plataforma](/es/docs/setup/platform-setup/).

Sigue estos pasos para empezar con Istio:

1. [Descargar e instalar Istio](#download)
1. [Desplegar la aplicación de ejemplo](#bookinfo)
1. [Abrir la aplicación al tráfico externo](#ip)
1. [Ver el dashboard](#dashboard)

## Descargar Istio {#download}

1.  Ve a la página de [versiones de Istio]({{< istio_release_url >}}) para
    descargar el archivo de instalación para tu sistema operativo, o descarga y
    extrae automáticamente la versión más reciente (Linux o macOS):

    {{< text bash >}}
    $ curl -L https://istio.io/downloadIstio | sh -
    {{< /text >}}

    {{< tip >}}
    El comando anterior descarga la versión más reciente (en orden numérico) de Istio.
    Puedes pasar variables en la línea de comandos para descargar una versión específica
    o para sobrescribir la arquitectura del procesador.
    Por ejemplo, para descargar Istio {{< istio_full_version >}} para la arquitectura x86_64,
    ejecuta:

    {{< text bash >}}
    $ curl -L https://istio.io/downloadIstio | ISTIO_VERSION={{< istio_full_version >}} TARGET_ARCH=x86_64 sh -
    {{< /text >}}

    {{< /tip >}}

1.  Muévete al directorio del paquete de Istio. Por ejemplo, si el paquete es
    `istio-{{< istio_full_version >}}`:

    {{< text syntax=bash snip_id=none >}}
    $ cd istio-{{< istio_full_version >}}
    {{< /text >}}

    El directorio de instalación contiene:

    - Aplicaciones de ejemplo en `samples/`
    - El binario cliente [`istioctl`](/es/docs/reference/commands/istioctl) en el
      directorio `bin/`.

1.  Agrega el cliente `istioctl` a tu path (Linux o macOS):

    {{< text bash >}}
    $ export PATH=$PWD/bin:$PATH
    {{< /text >}}

## Instalar Istio {#install}

1.  Para esta instalación usamos el
    [perfil de configuración](/es/docs/setup/additional-setup/config-profiles/) `demo`. Se
    eligió porque tiene un buen conjunto de valores por defecto para pruebas, pero hay otros
    perfiles para producción o para pruebas de rendimiento.

    {{< warning >}}
    Si tu plataforma tiene un perfil de configuración específico del proveedor, p. ej., Openshift, úsalo
    en el siguiente comando en lugar del perfil `demo`. Consulta las
    [instrucciones de tu plataforma](/es/docs/setup/platform-setup/) para más detalles.
    {{< /warning >}}

    {{< text bash >}}
    $ istioctl install --set profile=demo -y
    ✔ Istio core installed
    ✔ Istiod installed
    ✔ Egress gateways installed
    ✔ Ingress gateways installed
    ✔ Installation complete
    {{< /text >}}

1.  Agrega una etiqueta al namespace para indicarle a Istio que inyecte automáticamente proxies
    sidecar de Envoy cuando despliegues tu aplicación más adelante:

    {{< text bash >}}
    $ kubectl label namespace default istio-injection=enabled
    namespace/default labeled
    {{< /text >}}

## Desplegar la aplicación de ejemplo {#bookinfo}

1.  Despliega la [aplicación de ejemplo `Bookinfo`](/es/docs/examples/bookinfo/):

    {{< text bash >}}
    $ kubectl apply -f @samples/bookinfo/platform/kube/bookinfo.yaml@
    service/details created
    serviceaccount/bookinfo-details created
    deployment.apps/details-v1 created
    service/ratings created
    serviceaccount/bookinfo-ratings created
    deployment.apps/ratings-v1 created
    service/reviews created
    serviceaccount/bookinfo-reviews created
    deployment.apps/reviews-v1 created
    deployment.apps/reviews-v2 created
    deployment.apps/reviews-v3 created
    service/productpage created
    serviceaccount/bookinfo-productpage created
    deployment.apps/productpage-v1 created
    {{< /text >}}

1.  La aplicación se iniciará. A medida que cada pod esté listo, el sidecar de Istio se
    desplegará junto con él.

    {{< text bash >}}
    $ kubectl get services
    NAME          TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
    details       ClusterIP   10.0.0.212      <none>        9080/TCP   29s
    kubernetes    ClusterIP   10.0.0.1        <none>        443/TCP    25m
    productpage   ClusterIP   10.0.0.57       <none>        9080/TCP   28s
    ratings       ClusterIP   10.0.0.33       <none>        9080/TCP   29s
    reviews       ClusterIP   10.0.0.28       <none>        9080/TCP   29s
    {{< /text >}}

    y

    {{< text bash >}}
    $ kubectl get pods
    NAME                              READY   STATUS    RESTARTS   AGE
    details-v1-558b8b4b76-2llld       2/2     Running   0          2m41s
    productpage-v1-6987489c74-lpkgl   2/2     Running   0          2m40s
    ratings-v1-7dc98c7588-vzftc       2/2     Running   0          2m41s
    reviews-v1-7f99cc4496-gdxfn       2/2     Running   0          2m41s
    reviews-v2-7d79d5bd5d-8zzqd       2/2     Running   0          2m41s
    reviews-v3-7dbcdcbc56-m8dph       2/2     Running   0          2m41s
    {{< /text >}}

    {{< tip >}}
    Vuelve a ejecutar el comando anterior y espera hasta que todos los pods indiquen READY `2/2` y
    STATUS `Running` antes de pasar al siguiente paso. Esto puede tardar unos minutos
    según tu plataforma.
    {{< /tip >}}

1.  Verifica que todo funcione correctamente hasta este punto. Ejecuta este comando para
    ver si la aplicación se está ejecutando dentro del clúster y sirve páginas HTML,
    comprobando el título de la página en la respuesta:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=ratings -o jsonpath='{.items[0].metadata.name}')" -c ratings -- curl -sS productpage:9080/productpage | grep -o "<title>.*</title>"
    <title>Simple Bookstore App</title>
    {{< /text >}}

## Abrir la aplicación al tráfico externo {#ip}

La aplicación Bookinfo está desplegada, pero no es accesible desde el exterior. Para que lo sea,
necesitas crear un
[ingress gateway de Istio](/es/docs/concepts/traffic-management/#gateways), que asigna un path a una
ruta en el borde de tu mesh.

1.  Asocia esta aplicación con el gateway de Istio:

    {{< text bash >}}
    $ kubectl apply -f @samples/bookinfo/networking/bookinfo-gateway.yaml@
    gateway.networking.istio.io/bookinfo-gateway created
    virtualservice.networking.istio.io/bookinfo created
    {{< /text >}}

1.  Asegúrate de que no haya problemas con la configuración:

    {{< text bash >}}
    $ istioctl analyze
    ✔ No validation issues found when analyzing namespace: default.
    {{< /text >}}

### Determinar la IP y los puertos de entrada {#determining-the-ingress-ip-and-ports}

Sigue estas instrucciones para establecer las variables `INGRESS_HOST` e `INGRESS_PORT`
para acceder al gateway. Usa las pestañas para elegir las instrucciones de la
plataforma que hayas elegido:

{{< tabset category-name="gateway-ip" >}}

{{< tab name="Minikube" category-value="external-lb" >}}

Ejecuta este comando en una nueva ventana de terminal para iniciar un túnel de Minikube que
envíe tráfico a tu ingress gateway de Istio. Esto proporcionará un balanceador de carga
externo, `EXTERNAL-IP`, para `service/istio-ingressgateway`.

{{< text bash >}}
$ minikube tunnel
{{< /text >}}

Establece el host y los puertos de entrada:

{{< text bash >}}
$ export INGRESS_HOST=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
$ export INGRESS_PORT=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="http2")].port}')
$ export SECURE_INGRESS_PORT=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="https")].port}')
{{< /text >}}

Asegúrate de que se hayan asignado correctamente una dirección IP y los puertos a cada variable de entorno:

{{< text bash >}}
$ echo "$INGRESS_HOST"
127.0.0.1
{{< /text >}}

{{< text bash >}}
$ echo "$INGRESS_PORT"
80
{{< /text >}}

{{< text bash >}}
$ echo "$SECURE_INGRESS_PORT"
443
{{< /text >}}

{{< /tab >}}

{{< tab name="Other platforms" category-value="node-port" >}}

Ejecuta el siguiente comando para determinar si tu clúster de Kubernetes se ejecuta en un entorno que admite balanceadores de carga externos:

{{< text bash >}}
$ kubectl get svc istio-ingressgateway -n istio-system
NAME                   TYPE           CLUSTER-IP       EXTERNAL-IP     PORT(S)                                      AGE
istio-ingressgateway   LoadBalancer   172.21.109.129   130.211.10.121  80:31380/TCP,443:31390/TCP,31400:31400/TCP   17h
{{< /text >}}

Si el valor de `EXTERNAL-IP` está establecido, tu entorno tiene un balanceador de carga externo que puedes usar para el ingress gateway.
Si el valor de `EXTERNAL-IP` es `<none>` (o permanece indefinidamente en `<pending>`), tu entorno no proporciona un balanceador de carga externo para el ingress gateway.
En ese caso, puedes acceder al gateway mediante el [node port](https://kubernetes.io/docs/concepts/services-networking/service/#type-nodeport) del servicio.

Elige las instrucciones que correspondan a tu entorno:

**Sigue estas instrucciones si determinaste que tu entorno tiene un balanceador de carga externo.**

Establece la IP y los puertos de entrada:

{{< text bash >}}
$ export INGRESS_HOST=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
$ export INGRESS_PORT=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="http2")].port}')
$ export SECURE_INGRESS_PORT=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="https")].port}')
{{< /text >}}

{{< warning >}}
En ciertos entornos, el balanceador de carga puede exponerse mediante un nombre de host en lugar de una dirección IP.
En ese caso, el valor de `EXTERNAL-IP` del ingress gateway no será una dirección IP,
sino un nombre de host, y el comando anterior no habrá podido establecer la variable de entorno `INGRESS_HOST`.
Usa el siguiente comando para corregir el valor de `INGRESS_HOST`:

{{< text bash >}}
$ export INGRESS_HOST=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
{{< /text >}}

{{< /warning >}}

**Sigue estas instrucciones si tu entorno no tiene un balanceador de carga externo y usa un node port en su lugar.**

Establece los puertos de entrada:

{{< text bash >}}
$ export INGRESS_PORT=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="http2")].nodePort}')
$ export SECURE_INGRESS_PORT=$(kubectl -n istio-system get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="https")].nodePort}')
{{< /text >}}

_GKE:_

{{< text bash >}}
$ export INGRESS_HOST=worker-node-address
{{< /text >}}

Necesitas crear reglas de firewall para permitir el tráfico TCP hacia los puertos del servicio `ingressgateway`.
Ejecuta los siguientes comandos para permitir el tráfico en el puerto HTTP, en el puerto seguro (HTTPS) o en ambos:

{{< text bash >}}
$ gcloud compute firewall-rules create allow-gateway-http --allow "tcp:$INGRESS_PORT"
$ gcloud compute firewall-rules create allow-gateway-https --allow "tcp:$SECURE_INGRESS_PORT"
{{< /text >}}

_IBM Cloud Kubernetes Service:_

{{< text bash >}}
$ ibmcloud ks workers --cluster cluster-name-or-id
$ export INGRESS_HOST=public-IP-of-one-of-the-worker-nodes
{{< /text >}}

_Docker For Desktop:_

{{< text bash >}}
$ export INGRESS_HOST=127.0.0.1
{{< /text >}}

_Otros entornos:_

{{< text bash >}}
$ export INGRESS_HOST=$(kubectl get po -l istio=ingressgateway -n istio-system -o jsonpath='{.items[0].status.hostIP}')
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

1.  Establece `GATEWAY_URL`:

    {{< text bash >}}
    $ export GATEWAY_URL=$INGRESS_HOST:$INGRESS_PORT
    {{< /text >}}

1.  Asegúrate de que se hayan asignado correctamente una dirección IP y un puerto a la variable de entorno:

    {{< text bash >}}
    $ echo "$GATEWAY_URL"
    127.0.0.1:80
    {{< /text >}}

### Verificar el acceso externo {#confirm}

Confirma que la aplicación Bookinfo es accesible desde el exterior
abriendo la página de producto de Bookinfo en un navegador.

1.  Ejecuta el siguiente comando para obtener la dirección externa de la aplicación Bookinfo.

    {{< text bash >}}
    $ echo "http://$GATEWAY_URL/productpage"
    {{< /text >}}

1.  Pega la salida del comando anterior en tu navegador web y confirma que se muestra la página de producto de Bookinfo.

## Ver el dashboard {#dashboard}

Istio se integra con [varias](/es/docs/ops/integrations) aplicaciones de telemetría. Estas pueden ayudarte a
entender la estructura de tu service mesh, mostrar la topología del mesh y analizar el estado de tu mesh.

Usa las siguientes instrucciones para desplegar el dashboard de [Kiali](/es/docs/ops/integrations/kiali/), junto con [Prometheus](/es/docs/ops/integrations/prometheus/), [Grafana](/es/docs/ops/integrations/grafana) y [Jaeger](/es/docs/ops/integrations/jaeger/).

1.  Instala [Kiali y los demás addons]({{< github_tree >}}/samples/addons) y espera a que se desplieguen.

    {{< text bash >}}
    $ kubectl apply -f samples/addons
    $ kubectl rollout status deployment/kiali -n istio-system
    Waiting for deployment "kiali" rollout to finish: 0 of 1 updated replicas are available...
    deployment "kiali" successfully rolled out
    {{< /text >}}

    {{< tip >}}
    Si se producen errores al intentar instalar los addons, vuelve a ejecutar el comando. Puede
    haber problemas de sincronización que se resolverán al ejecutar el comando de nuevo.
    {{< /tip >}}

1.  Accede al dashboard de Kiali.

    {{< text bash >}}
    $ istioctl dashboard kiali
    {{< /text >}}

1.  En el menú de navegación de la izquierda, selecciona _Graph_ y, en el desplegable _Namespace_, selecciona _default_.

    {{< tip >}}
    {{< boilerplate trace-generation >}}
    {{< /tip >}}

    El dashboard de Kiali muestra una vista general de tu mesh con las relaciones
    entre los servicios de la aplicación de ejemplo `Bookinfo`. También ofrece
    filtros para visualizar el flujo de tráfico.

    {{< image link="./kiali-example2.png" caption="Dashboard de Kiali" >}}

## Próximos pasos {#next-steps}

¡Felicitaciones por completar la instalación de evaluación!

Estas tareas son un excelente punto de partida para que los principiantes sigan evaluando las funciones
de Istio con esta instalación `demo`:

- [Enrutamiento de solicitudes](/es/docs/tasks/traffic-management/request-routing/)
- [Inyección de fallos](/es/docs/tasks/traffic-management/fault-injection/)
- [Desplazamiento de tráfico](/es/docs/tasks/traffic-management/traffic-shifting/)
- [Consultar métricas](/es/docs/tasks/observability/metrics/querying-metrics/)
- [Visualizar métricas](/es/docs/tasks/observability/metrics/using-istio-dashboard/)
- [Acceder a servicios externos](/es/docs/tasks/traffic-management/egress/egress-control/)
- [Visualizar tu mesh](/es/docs/tasks/observability/kiali/)

Antes de personalizar Istio para usarlo en producción, consulta estos recursos:

- [Modelos de despliegue](/es/docs/ops/deployment/deployment-models/)
- [Mejores prácticas de despliegue](/es/docs/ops/best-practices/deployment/)
- [Requisitos de los pods](/es/docs/ops/deployment/application-requirements/)
- [Instrucciones generales de instalación](/es/docs/setup/)

## Únete a la comunidad de Istio {#join-the-istio-community}

Te invitamos a hacer preguntas y a darnos tu opinión uniéndote a la
[comunidad de Istio](/get-involved/).

## Desinstalar {#uninstall}

Para eliminar la aplicación de ejemplo `Bookinfo` y su configuración, consulta
[Limpieza de `Bookinfo`](/es/docs/examples/bookinfo/#cleanup).

La desinstalación de Istio elimina los permisos de RBAC y todos los recursos que dependen jerárquicamente
del namespace `istio-system`. Puedes ignorar sin problema los errores sobre recursos
inexistentes, ya que pueden haberse eliminado de forma jerárquica.

{{< text bash >}}
$ kubectl delete -f @samples/addons@
$ istioctl uninstall -y --purge
{{< /text >}}

El namespace `istio-system` no se elimina por defecto.
Si ya no lo necesitas, usa el siguiente comando para eliminarlo:

{{< text bash >}}
$ kubectl delete namespace istio-system
{{< /text >}}

La etiqueta que indica a Istio que inyecte automáticamente proxies sidecar de Envoy no se elimina por defecto.
Si ya no la necesitas, usa el siguiente comando para eliminarla:

{{< text bash >}}
$ kubectl label namespace default istio-injection-
{{< /text >}}
