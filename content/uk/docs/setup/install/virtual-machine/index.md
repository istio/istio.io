---
title: Встановлення віртуальної машини
description: Розгорніть Istio та підключіть до нього робоче навантаження, що працює у віртуальній машині.
weight: 60
keywords:
- kubernetes
- virtual-machine
- gateways
- vms
owner: istio/wg-environments-maintainers
test: yes
---

Дотримуйтесь цього посібника, щоб розгорнути мережу Istio та підключити до неї віртуальну машину.

## Передумови {#prerequisites}

1. [Завантажте реліз Istio](/docs/setup/additional-setup/download-istio-release/)
2. Виконайте необхідні [специфічні для платформи налаштування](/docs/setup/platform-setup/)
3. Перевірте вимоги [для Podʼів та сервісів](/docs/ops/deployment/application-requirements/)
4. Віртуальні машини повинні мати IP-зʼєднання з ingress gateway у зʼєднувальній сервісній мережі, а також, за бажанням, з кожним podʼом у мережі через L3-мережі, якщо потрібна підвищена продуктивність.
5. Ознайомтесь з [Архітектурою віртуальних машин](/docs/ops/deployment/vm-architecture/) для отримання загального уявлення про архітектуру інтеграції віртуальних машин в Istio.

## Підготовка середовища для посібника {#prepare-the-guide-environment}

1. Створіть віртуальну машину.
2. Встановіть змінні середовища `VM_APP`, `WORK_DIR`, `VM_NAMESPACE` та `SERVICE_ACCOUNT` на вашій машині, яку ви використовуєте для налаштування кластера. (наприклад, `WORK_DIR="${HOME}/vmintegration"`):

    {{< tabset category-name="network-mode" >}}

    {{< tab name="Одна мережа" category-value="single" >}}

    {{< text bash >}}
    $ VM_APP="<назва застосунку, який буде працювати на цій ВМ>"
    $ VM_NAMESPACE="<назва вашого простору імен для сервісів>"
    $ WORK_DIR="<тека для сертифікатів>"
    $ SERVICE_ACCOUNT="<назва службового облікового запису Kubernetes, який ви хочете використовувати для вашої ВМ>"
    $ CLUSTER_NETWORK=""
    $ VM_NETWORK=""
    {{< /text >}}

    {{< /tab >}}

    {{< tab name="Кілька мереж" category-value="multiple" >}}

    {{< text bash >}}
    $ VM_APP="<назва застосунку, який буде працювати на цій ВМ>"
    $ VM_NAMESPACE="<назва вашого простору імен для сервісів>"
    $ WORK_DIR="<тека для сертифікатів>"
    $ SERVICE_ACCOUNT="<назва службового облікового запису Kubernetes, який ви хочете використовувати для вашої ВМ>"
    $ # За потреби змініть назви мереж
    $ CLUSTER_NETWORK="kube-network"
    $ VM_NETWORK="vm-network"
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

3. Створіть робочу теку на вашій машині для налаштування кластера:

    {{< text syntax=bash snip_id=setup_wd >}}
    $ mkdir -p "${WORK_DIR}"
    {{< /text >}}

## Встановлення панелі управління Istio {#install-the-istio-control-plane}

Якщо у вашому кластері вже є панель управління Istio, ви можете пропустити кроки встановлення, але вам все ще потрібно буде відкрити панель управління для доступу віртуальної машини.

Встановіть Istio та експонуйте панель управління в кластері, щоб ваша віртуальна машина могла отримати до неї доступ.

{{< tip >}}
{{< boilerplate gateway-api-choose >}}
{{< /tip >}}

1. Створіть специфікацію `IstioOperator` для встановлення.

    {{< text syntax="bash yaml" snip_id=setup_iop >}}
    $ cat <<EOF > ./vm-cluster.yaml
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      name: istio
    spec:
      values:
        global:
          network: "${CLUSTER_NETWORK}"
    EOF
    {{< /text >}}

1. Встановіть Istio.

    {{< text syntax=bash snip_id=install_istio >}}
    $ istioctl install -f vm-cluster.yaml
    {{< /text >}}

1. Розгорніть шлюз east-west:

    {{< tabset category-name="config-api" >}}

    {{< tab name="Istio APIs" category-value="istio-apis" >}}

    {{< warning >}}
    Якщо панель управління було встановлено з ревізією, додайте прапорець `--revision rev` до команди `gen-eastwest-gateway.sh`.
    {{< /warning >}}

    {{< tabset category-name="network-mode" >}}

    {{< tab name="Одна мережа" category-value="single" >}}

    {{< text syntax=bash snip_id=install_eastwest >}}
    $ @samples/multicluster/gen-eastwest-gateway.sh@ --single-cluster | istioctl install -y -f -
    {{< /text >}}

    {{< /tab >}}

    {{< tab name="Кілька мереж" category-value="multiple" >}}

    {{< text syntax=bash snip_id=install_eastwest_multinetwork >}}
    $ @samples/multicluster/gen-eastwest-gateway.sh@ \
        --network "${CLUSTER_NETWORK}" | \
        istioctl install -y -f -
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

    Ця команда створює сервіс `istio-eastwestgateway` у просторі імен `istio-system`. Запишіть його назву: вона знадобиться для створення файлів віртуальної машини.

    {{< text syntax=bash snip_id=set_eastwest_service >}}
    $ EASTWEST_GATEWAY_SERVICE="istio-eastwestgateway"
    {{< /text >}}

    {{< /tab >}}

    {{< tab name="Gateway API" category-value="gateway-api" >}}

    CRD Kubernetes Gateway API типово не встановлені в більшості кластерів Kubernetes, тому встановіть їх перед використанням Gateway API:

    {{< text syntax=bash snip_id=install_crds >}}
    $ kubectl get crd tlsroutes.gateway.networking.k8s.io &> /dev/null || \
      { kubectl kustomize "github.com/kubernetes-sigs/gateway-api/config/crd?ref={{< k8s_gateway_api_version >}}" | kubectl apply -f -; }
    {{< /text >}}

    {{< warning >}}
    Якщо ви використовуєте версійну інсталяцію istiod і не маєте стандартної ревізії або тегу, можливо, потрібно додати мітку `istio.io/rev` до наведеного нижче маніфесту `Gateway`.
    {{< /warning >}}

    {{< tabset category-name="network-mode" >}}

    {{< tab name="Одна мережа" category-value="single" >}}

    Віртуальній машині потрібно досягати istiod через шлюз, тому `Gateway` відкриває порти виявлення istiod і вебхука як слухачі TLS passthrough:

    {{< text syntax="bash yaml" snip_id=install_eastwest_gtwapi >}}
    $ kubectl apply -f - <<EOF
    apiVersion: gateway.networking.k8s.io/v1
    kind: Gateway
    metadata:
      name: eastwestgateway
      namespace: istio-system
    spec:
      gatewayClassName: istio
      listeners:
      - name: tls-istiod
        port: 15012
        protocol: TLS
        tls:
          mode: Passthrough
      - name: tls-istiodwebhook
        port: 15017
        protocol: TLS
        tls:
          mode: Passthrough
    EOF
    {{< /text >}}

    {{< /tab >}}

    {{< tab name="Кілька мереж" category-value="multiple" >}}

    Окрім портів istiod, `Gateway` потрібен слухач для передавання міжмережевого трафіку сервісів. Мітка `topology.istio.io/network` позначає шлюз як шлюз із кількома мережами, а параметр `gateway.istio.io/listener-protocol: auto-passthrough` налаштовує Istio на маршрутизацію цього слухача за SNI:

    {{< text syntax="bash yaml" snip_id=install_eastwest_gtwapi_multinetwork >}}
    $ kubectl apply -f - <<EOF
    apiVersion: gateway.networking.k8s.io/v1
    kind: Gateway
    metadata:
      name: eastwestgateway
      namespace: istio-system
      labels:
        topology.istio.io/network: "${CLUSTER_NETWORK}"
    spec:
      gatewayClassName: istio
      listeners:
      - name: tls-passthrough
        port: 15443
        protocol: TLS
        tls:
          mode: Passthrough
          options:
            gateway.istio.io/listener-protocol: auto-passthrough
      - name: tls-istiod
        port: 15012
        protocol: TLS
        tls:
          mode: Passthrough
      - name: tls-istiodwebhook
        port: 15017
        protocol: TLS
        tls:
          mode: Passthrough
    EOF
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

    Istio автоматично розгортає шлюз і створює для нього сервіс, названий за ресурсом `Gateway` та його класом. Запишіть його назву: вона знадобиться для створення файлів віртуальної машини.

    {{< text syntax=bash snip_id=set_eastwest_service_gtwapi >}}
    $ EASTWEST_GATEWAY_SERVICE="eastwestgateway-istio"
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

1. Експонуйте сервіси всередині кластера через шлюз east-west:

    {{< tabset category-name="config-api" >}}

    {{< tab name="Istio APIs" category-value="istio-apis" >}}

    {{< tabset category-name="network-mode" >}}

    {{< tab name="Одна мережа" category-value="single" >}}

    Експонуйте панель управління:

    {{< text syntax=bash snip_id=expose_istio >}}
    $ kubectl apply -n istio-system -f @samples/multicluster/expose-istiod.yaml@
    {{< /text >}}

    {{< /tab >}}

    {{< tab name="Кілька мереж" category-value="multiple" >}}

    Експонуйте панель управління:

    {{< text syntax=bash snip_id=expose_istio_multinetwork >}}
    $ kubectl apply -n istio-system -f @samples/multicluster/expose-istiod.yaml@
    {{< /text >}}

    Експонуйте сервіси кластера:

    {{< text syntax=bash snip_id=expose_services_multinetwork >}}
    $ kubectl apply -n istio-system -f @samples/multicluster/expose-services.yaml@
    {{< /text >}}

    Переконайтеся, що простір імен `istio-system` має мітку з визначеною мережею кластера:

    {{< text syntax=bash snip_id=label_istio_system_network >}}
    $ kubectl label namespace istio-system topology.istio.io/network="${CLUSTER_NETWORK}"
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

    {{< /tab >}}

    {{< tab name="Gateway API" category-value="gateway-api" >}}

    Експонуйте панель управління, привʼязавши `TLSRoute` до кожного слухача istiod. Маршрути зіставляють SNI, який надає віртуальна машина: це частина хоста в `discoveryAddress`, записана `istioctl x workload entry configure` у `mesh.yaml`. Зверніть увагу, що слухач вебхука передає запити на порт `443` сервісу `istiod`:

    {{< text syntax="bash yaml" snip_id=expose_istio_gtwapi >}}
    $ kubectl apply -f - <<EOF
    apiVersion: gateway.networking.k8s.io/v1
    kind: TLSRoute
    metadata:
      name: istiod
      namespace: istio-system
    spec:
      parentRefs:
      - name: eastwestgateway
        sectionName: tls-istiod
      hostnames:
      - istiod.istio-system.svc
      rules:
      - backendRefs:
        - name: istiod
          port: 15012
    ---
    apiVersion: gateway.networking.k8s.io/v1
    kind: TLSRoute
    metadata:
      name: istiod-webhook
      namespace: istio-system
    spec:
      parentRefs:
      - name: eastwestgateway
        sectionName: tls-istiodwebhook
      hostnames:
      - istiod.istio-system.svc
      rules:
      - backendRefs:
        - name: istiod
          port: 443
    EOF
    {{< /text >}}

    {{< warning >}}
    Якщо панель управління встановлено з ревізією без стандартної ревізії або тегу, віртуальна машина підключатиметься до `istiod-<rev>.istio-system.svc`. Використайте це імʼя хоста в обох маршрутах.
    {{< /warning >}}

    {{< tabset category-name="network-mode" >}}

    {{< tab name="Одна мережа" category-value="single" >}}

    Додаткове налаштування не потрібне. Віртуальна машина безпосередньо досягає podʼів у кластері через мережу L3.

    {{< /tab >}}

    {{< tab name="Кілька мереж" category-value="multiple" >}}

    Сервіси кластера вже експоновані слухачем `auto-passthrough`, налаштованим у `Gateway`, тому для них не потрібен маршрут. Потрібно лише додати до простору імен istio-system мітку визначеної мережі кластера:

    {{< text syntax=bash snip_id=label_istio_system_network_gtwapi >}}
    $ kubectl label namespace istio-system topology.istio.io/network="${CLUSTER_NETWORK}"
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

    {{< /tab >}}

    {{< /tabset >}}

## Налаштування простору імен для віртуальної машини {#configure-the-vm-namespace}

1. Створіть простір імен, який буде хостити віртуальну машину:

    {{< text syntax=bash snip_id=install_namespace >}}
    $ kubectl create namespace "${VM_NAMESPACE}"
    {{< /text >}}

2. Створіть службовий обліковий запис для віртуальної машини:

    {{< text syntax=bash snip_id=install_sa >}}
    $ kubectl create serviceaccount "${SERVICE_ACCOUNT}" -n "${VM_NAMESPACE}"
    {{< /text >}}

## Створіть файли для передачі на віртуальну машину {#create-files-to-transfer-to-the-virtual-machine}

Спочатку створіть шаблон `WorkloadGroup` для віртуальної машини:

{{< text syntax=bash snip_id=create_wg >}}
$ cat <<EOF > workloadgroup.yaml
apiVersion: networking.istio.io/v1
kind: WorkloadGroup
metadata:
  name: "${VM_APP}"
  namespace: "${VM_NAMESPACE}"
spec:
  metadata:
    labels:
      app: "${VM_APP}"
  template:
    serviceAccount: "${SERVICE_ACCOUNT}"
    network: "${VM_NETWORK}"
EOF
{{< /text >}}

Щоб дозволити автоматичне створення `WorkloadEntry`, додайте `WorkloadGroup` до кластера:

{{< text syntax=bash snip_id=apply_wg >}}
$ kubectl --namespace "${VM_NAMESPACE}" apply -f workloadgroup.yaml
{{< /text >}}

{{< tip >}}
Перевірки стану застосунку мають той самий API і поведінку, що й [перевірки готовності Kubernetes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/). Додайте `probe` до специфікації `WorkloadGroup`, наприклад, щоб перевіряти точку доступу `/ready` вашого застосунку:

{{< text yaml >}}
spec:
  probe:
    periodSeconds: 5
    initialDelaySeconds: 1
    httpGet:
      port: 8080
      path: /ready
{{< /text >}}

З такою конфігурацією автоматично створений `WorkloadEntry` не буде позначено як "Ready", доки перевірка не пройде успішно.
{{< /tip >}}

Далі, використовуйте команду `istioctl x workload entry` для генерації:

* `cluster.env`: Містить метадані, які ідентифікують простір імен, службовий обліковий запис, CIDR мережі та (опціонально) порти вхідного трафіку, які слід захопити.
* `istio-token`: Токен Kubernetes, який використовується для отримання сертифікатів з CA.
* `mesh.yaml`: Надає `ProxyConfig` для налаштування `discoveryAddress`, перевірок стану справності та деяких опцій автентифікації.
* `root-cert.pem`: Кореневий сертифікат, що використовується для автентифікації.
* `hosts`: Доповнення до `/etc/hosts`, яке проксі використовуватиме для підключення до istiod для xDS.

{{< idea >}}
Складніший варіант включає налаштування DNS на віртуальній машині для посилання на зовнішній DNS сервер. Цей варіант виходить за межі цього посібника.
{{< /idea >}}

{{< tabset category-name="registration-mode" >}}

{{< tab name="Стандартно" category-value="default" >}}

{{< text syntax=bash snip_id=configure_wg_default >}}
$ istioctl x workload entry configure \
    -f workloadgroup.yaml \
    -o "${WORK_DIR}" \
    --ingressService "${EASTWEST_GATEWAY_SERVICE}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Автоматизоване створення WorkloadEntry" category-value="autoreg" >}}

{{< boilerplate alpha >}}

{{< text syntax=bash snip_id=configure_wg >}}
$ istioctl x workload entry configure \
    -f workloadgroup.yaml \
    -o "${WORK_DIR}" \
    --ingressService "${EASTWEST_GATEWAY_SERVICE}" \
    --autoregister
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

{{< tip >}}
Згенерований файл `hosts` зіставляє імʼя хоста istiod з IP-адресою шлюзу east-west. Команда отримує адресу з IP-адреси балансувальника навантаження або зовнішньої IP-адреси сервісу, переданого через `--ingressService`.

Якщо адресу не вдається визначити як IP-адресу через відсутність сервісу або тому, що балансувальник доступний за іменем хоста, файл `hosts` буде порожнім і віртуальна машина не зможе підключитися до istiod. Передайте адресу шлюзу явно через `--ingressIP`.

Також можна відкрити istiod за DNS-іменем, яке вже розпізнається віртуальною машиною, і пропустити крок із `/etc/hosts`. Для цього встановіть панель управління з `values.pilot.env.ISTIOD_CUSTOM_HOST`, щоб istiod підписував сертифікат сервера для цього імені; замініть `discoveryAddress` у `mesh.yaml` на `<custom-host>:15012` і встановіть у `cluster.env` таке саме значення для `CA_ADDR`.
{{< /tip >}}

## Налаштування віртуальної машини {#configure-the-virtual-machine}

Виконайте наступні команди на віртуальній машині, яку ви хочете додати до мережі Istio:

1. Виконайте захищену передачу файлів з `"${WORK_DIR}"` до віртуальної машини. Який спосіб ви виберете для передачі цих файлів, залежить від вашої політики інформаційної безпеки. Для зручності в цьому посібнику, передайте всі необхідні файли в `"${HOME}"` на віртуальній машині.

2. Встановіть кореневий сертифікат у `/etc/certs`:

    {{< text bash >}}
    $ sudo mkdir -p /etc/certs
    $ sudo cp "${HOME}"/root-cert.pem /etc/certs/root-cert.pem
    {{< /text >}}

3. Встановіть токен у `/var/run/secrets/tokens`:

    {{< text bash >}}
    $ sudo mkdir -p /var/run/secrets/tokens
    $ sudo cp "${HOME}"/istio-token /var/run/secrets/tokens/istio-token
    {{< /text >}}

4. Встановіть пакет, що містить середовище виконання інтеграції Istio для віртуальних машин:

    {{< tabset category-name="vm-os" >}}

    {{< tab name="Debian" category-value="debian" >}}

    {{< text syntax=bash snip_id=none >}}
    $ curl -LO https://storage.googleapis.com/istio-release/releases/{{< istio_full_version >}}/deb/istio-sidecar.deb
    $ sudo dpkg -i istio-sidecar.deb
    {{< /text >}}

    {{< /tab >}}

    {{< tab name="CentOS" category-value="centos" >}}

    Примітка: наразі підтримується лише CentOS 8.

    {{< text syntax=bash snip_id=none >}}
    $ curl -LO https://storage.googleapis.com/istio-release/releases/{{< istio_full_version >}}/rpm/istio-sidecar.rpm
    $ sudo rpm -i istio-sidecar.rpm
    {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

5. Встановіть `cluster.env` в теку `/var/lib/istio/envoy/`:

    {{< text bash >}}
    $ sudo cp "${HOME}"/cluster.env /var/lib/istio/envoy/cluster.env
    {{< /text >}}

6. Встановіть [Mesh Config](/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig) в `/etc/istio/config/mesh`:

    {{< text bash >}}
    $ sudo cp "${HOME}"/mesh.yaml /etc/istio/config/mesh
    {{< /text >}}

7. Додайте хост istiod до `/etc/hosts`:

    {{< text bash >}}
    $ sudo sh -c 'cat $(eval echo ~$SUDO_USER)/hosts >> /etc/hosts'
    {{< /text >}}

8. Передайте права власності на файли в `/etc/certs/` та `/var/lib/istio/envoy/` до проксі Istio:

    {{< text bash >}}
    $ sudo mkdir -p /etc/istio/proxy
    $ sudo chown -R istio-proxy /var/lib/istio /etc/certs /etc/istio/proxy /etc/istio/config /var/run/secrets /etc/certs/root-cert.pem
    {{< /text >}}

## Запуск Istio у віртуальній машині {#start-istio-within-the-virtual-machine}

1. Запустіть агента Istio:

    {{< text bash >}}
    $ sudo systemctl start istio
    {{< /text >}}

## Переконайтеся в успішності роботи Istio {#verify-istio-works-successfully}

1. Перевірте журнал `/var/log/istio/istio.log`. Ви повинні побачити записи, подібні до наведених нижче:

    {{< text bash >}}
    $ 2020-08-21T01:32:17.748413Z info sds resource:default pushed key/cert pair to proxy
    $ 2020-08-21T01:32:20.270073Z info sds resource:ROOTCA new connection
    $ 2020-08-21T01:32:20.270142Z info sds Skipping waiting for gateway secret
    $ 2020-08-21T01:32:20.270279Z info cache adding watcher for file ./etc/certs/root-cert.pem
    $ 2020-08-21T01:32:20.270347Z info cache GenerateSecret from file ROOTCA
    $ 2020-08-21T01:32:20.270494Z info sds resource:ROOTCA pushed root cert to proxy
    $ 2020-08-21T01:32:20.270734Z info sds resource:default new connection
    $ 2020-08-21T01:32:20.270763Z info sds Skipping waiting for gateway secret
    $ 2020-08-21T01:32:20.695478Z info cache GenerateSecret default
    $ 2020-08-21T01:32:20.695595Z info sds resource:default pushed key/cert pair to proxy
    {{< /text >}}

1. Створіть простір імен для розгортання Service на основі Podʼів:

    {{< text bash >}}
    $ kubectl create namespace sample
    $ kubectl label namespace sample istio-injection=enabled
    {{< /text >}}

2. Розгорніть `HelloWorld` Service:

    {{< text bash >}}
    $ kubectl apply -n sample -f @samples/helloworld/helloworld.yaml@
    {{< /text >}}

3. Надсилайте запити з вашої віртуальної машини до Service:

    {{< text bash >}}
    $ curl helloworld.sample.svc:5000/hello
    Hello version: v1, instance: helloworld-v1-578dd69f69-fxwwk
    {{< /text >}}

## Наступні кроки {#next-steps}

Для отримання додаткової інформації про віртуальні машини:

* [Налагодження віртуальних машин](/docs/ops/diagnostic-tools/virtual-machines/) для усунення проблем із віртуальними машинами.
* [Bookinfo з віртуальною машиною](/docs/examples/virtual-machines/) для налаштування прикладу розгортання віртуальних машин.

## Видалення {#uninstall}

Зупиніть Istio у віртуальній машині:

{{< text bash >}}
$ sudo systemctl stop istio
{{< /text >}}

Потім видаліть пакет Istio-sidecar:

{{< tabset category-name="vm-os" >}}

{{< tab name="Debian" category-value="debian" >}}

{{< text bash >}}
$ sudo dpkg -r istio-sidecar
$ dpkg -s istio-sidecar
{{< /text >}}

{{< /tab >}}

{{< tab name="CentOS" category-value="centos" >}}

{{< text bash >}}
$ sudo rpm -e istio-sidecar
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

Щоб видалити Istio, виконайте наступну команду:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text syntax=bash snip_id=uninstall_istio >}}
$ kubectl delete -n istio-system -f @samples/multicluster/expose-istiod.yaml@
$ istioctl uninstall -y --purge
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text syntax=bash snip_id=uninstall_istio_gtwapi >}}
$ kubectl delete tlsroute istiod istiod-webhook -n istio-system
$ kubectl delete gtw eastwestgateway -n istio-system
$ istioctl uninstall -y --purge
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

Простір імен панелі управління (наприклад, `istio-system`) типово не видаляється. Якщо він більше не потрібен, видаліть його командою:

{{< text syntax=bash snip_id=delete_istio_namespace >}}
$ kubectl delete namespace istio-system
{{< /text >}}
