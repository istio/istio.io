---
title: Передумови, специфічні для певних платформ
description: Передумови для встановлення Istio в режимі навколишнього середовища, специфічні для конкретної платформи.
weight: 2
aliases:
  - /uk/docs/ops/ambient/install/platform-prerequisites
  - /latest/uk/docs/ops/ambient/install/platform-prerequisites
owner: istio/wg-environments-maintainers
test: no
---

Цей документ охоплює будь-які специфічні для платформи або середовища вимоги для установки Istio в режимі ambient.

## Платформа {#platform}

Деякі середовища Kubernetes вимагають налаштування різних параметрів конфігурації Istio для їх підтримки.

### Google Kubernetes Engine (GKE) {#google-kubernetes-engine-gke}

#### Профіль платформи {#platform-profile}

Під час використання GKE ви повинні додавати правильне значення `platform` до команд встановлення, оскільки GKE використовує нестандартне розташування двійкових файлів CNI, що вимагає перевизначення змінних в Helm.

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=gke --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=gke
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

#### Обмеження простору імен {#namespace-restrictions}

У GKE будь-які podʼи з `priorityClassName` [system-node-critical](https://kubernetes.io/docs/tasks/administer-cluster/guaranteed-scheduling-critical-addon-pods/) можуть бути встановлені лише в просторах імен, в яких визначено [ResourceQuota](https://kubernetes.io/docs/concepts/policy/resource-quotas/). Агент вузла Istio CNI та `ztunnel` обидва потребують класу `node-critical`.

Стандартно у GKE лише `kube-system` має визначений ResourceQuota для класу `node-critical`. Встановлення Istio з профілем `ambient` створює ResourceQuota у просторі імен `istio-system`.

Щоб встановити Istio в будь-який інший простір імен, ви повинні вручну створити ResourceQuota:

{{< text syntax=yaml >}}
apiVersion: v1
kind: ResourceQuota
metadata:
  name: gcp-critical-pods
  namespace: istio-system
spec:
  hard:
    pods: 1000
  scopeSelector:
    matchExpressions:
    - operator: In
      scopeName: PriorityClass
      values:
      - system-node-critical
{{< /text >}}

### Amazon Elastic Kubernetes Service (EKS) {#amazon-elastic-kubernetes-service-eks}

Якщо ви використовуєте EKS:

- з Amazon VPC CNI
- з увімкненим Pod ENI trunking
- **та** використовуєте прикріплені до подів SecurityGroups через [SecurityGroupPolicy](https://aws.github.io/aws-eks-best-practices/networking/sgpp/#enforcing-mode-use-strict-mode-for-isolating-pod-and-node-traffic)

[`POD_SECURITY_GROUP_ENFORCING_MODE` має бути явно встановлено у `standard`](https://github.com/aws/amazon-vpc-cni-k8s/blob/master/README.md#pod_security_group_enforcing_mode-v1110), інакше перевірка стану podʼів не вдасться. Це тому, що Istio використовує локальну SNAT-адресу для ідентифікації перевірок стану kubelet, а VPC CNI наразі неправильно маршрутизує локальні пакети в режимі `strict` Pod Security Group. Явне додавання виключення CIDR для локальної адреси до вашої SecurityGroup не працюватиме, оскільки режим Pod Security Group VPC CNI працює шляхом тихої маршрутизації трафіку через зʼєднання, пропускаючи їх через trunked `pod ENI` для забезпечення політики SecurityGroup. Оскільки [локальний трафік не маршрутизується через зʼєднання](https://datatracker.ietf.org/doc/html/rfc3927#section-2.6.2), функція Pod Security Group не може забезпечити політику для них як обмеження дизайну і відкидає пакети в режимі `strict`.

Існує [відкритий тікет в компоненті VPC CNI](https://github.com/aws/amazon-vpc-cni-k8s/issues/2797) для цього обмеження. Поточна рекомендація від команди VPC CNI — вимкнути режим `strict`, щоб обійти це, якщо ви використовуєте Pod Security Groups, або використовувати Kubernetes перевірки на основі `exec` для ваших podʼів замість перевірок на основі kubelet.

Ви можете перевірити, чи увімкнено pod ENI trunking, виконавши наступну команду:

{{< text syntax=bash >}}
$ kubectl set env daemonset aws-node -n kube-system --list | grep ENABLE_POD_ENI
{{< /text >}}

Ви можете перевірити, чи є у вашому кластері будь-які прикріплені до подів групи безпеки, виконавши таку команду:

{{< text syntax=bash >}}
$ kubectl get securitygrouppolicies.vpcresources.k8s.aws
{{< /text >}}

Ви можете встановити `POD_SECURITY_GROUP_ENFORCING_MODE=standard`, виконавши наступну команду, після чого перезапустіть відповідні поди:

{{< text syntax=bash >}}
$ kubectl set env daemonset aws-node -n kube-system POD_SECURITY_GROUP_ENFORCING_MODE=standard
{{< /text >}}

### k3d {#k3d}

Коли ви використовуєте [k3d](https://k3d.io/) зі стандартним Flannel CNI, вам потрібно додати коректне значення `platform` до вашої команди встановлення, оскільки k3d використовує нестандартні розташування для конфігурацій CNI та двійкових файлів, що потребують певних перевизначень в Helm.

1. Створіть кластер з вимкненим Traefik, щоб уникнути конфлікту з ingress gateways Istio:

    {{< text bash >}}
    $ k3d cluster create --api-port 6550 -p '9080:80@loadbalancer' -p '9443:443@loadbalancer' --agents 2 --k3s-arg '--disable=traefik@server:*'
    {{< /text >}}

2. Встановіть `global.platform=k3d` під час встановлення чартів Istio. Наприклад:

    {{< tabset category-name="install-method" >}}

    {{< tab name="Helm" category-value="helm" >}}

        {{< text syntax=bash >}}
        $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=k3d --wait
        {{< /text >}}

    {{< /tab >}}

    {{< tab name="istioctl" category-value="istioctl" >}}

        {{< text syntax=bash >}}
        $ istioctl install --set profile=ambient --set values.global.platform=k3d
        {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

### K3s {#k3s}

Коли ви використовуєте [K3s](https://k3s.io/) та один з його вбудованих CNIs, ви повинні додати правильне значення `platform` до ваших команд установки, оскільки K3s використовує нестандартні розташування для конфігурацій CNI та бінарних файлів, що вимагає деяких перевизначень в Helm. Для стандартних шляхів K3s Istio надає вбудовані перевизначення на основі значення `global.platform`.

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=k3s --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=k3s
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

Однак ці розташування можна перевизначити в K3s, [як зазначено в документації K3s](https://docs.k3s.io/cli/server#k3s-server-cli-help). Якщо ви використовуєте K3s із власним, не вбудованим CNI, K3s не задає шляхи CNI для `containerd`, тому `containerd` використовує стандартні `/etc/cni/net.d` і `/opt/cni/bin`. У цьому випадку не встановлюйте `global.platform=k3s` і задайте шляхи, які використовує ваш CNI. Докладніше див. [документацію K3s](https://docs.k3s.io/networking/basic-network-options#custom-cni). Якщо у файлі `/var/lib/rancher/k3s/agent/etc/containerd/config.toml` на вузлі задано `bin_dir` (або `bin_dirs`) і `conf_dir`, `containerd` використовує саме ці каталоги. Наприклад:

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --wait --set cniConfDir=/etc/cni/net.d --set cniBinDir=/opt/cni/bin
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.cni.cniConfDir=/etc/cni/net.d --set values.cni.cniBinDir=/opt/cni/bin
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### MicroK8s {#microk8s}

Якщо ви встановлюєте Istio на [MicroK8s](https://microk8s.io/), вам потрібно додати коректне значення `platform` до вашої команди встановлення, оскільки MicroK8s [використовує нестандартні розташування для конфігурації CNI та двійкових файлів](https://microk8s.io/docs/change-cidr). Наприклад:

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=microk8s --wait

    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=microk8s
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### minikube {#minikube}

Якщо ви використовуєте [minikube](https://kubernetes.io/docs/tasks/tools/install-minikube/) з [Docker-драйвером](https://minikube.sigs.k8s.io/docs/drivers/docker/), вам потрібно додати коректне значення `platform` до вашої команди встановлення, оскільки minikube з Docker використовує нестандартні привʼязки монтування шляхів для контейнерів. Наприклад:

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=minikube --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=minikube
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### Red Hat OpenShift {#red-hat-openshift}

OpenShift вимагає, щоб компоненти `ztunnel` та `istio-cni` були встановлені в просторі імен `kube-system`, і щоб для всіх чартів було встановлено `global.platform=openshift`.

Під час розгортання режиму панелі даних Ambient на OpenShift встановіть `routingViaHost: true` у специфікації `gatewayConfig`, щоб увімкнути режим шлюзу `local` для OVN-Kubernetes. Це одноразове налаштування є обовʼязковим, якщо ваші маніфести podʼів містять проби liveness або readiness, оскільки воно гарантує, що трафік проб маршрутизується через хост і застосовується до таблиці маршрутизації хоста, що необхідно для правильної роботи проб. Щоб налаштувати режим шлюзу під час роботи, виконайте кроки, описані [тут](https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/ovn-kubernetes_network_plugin/configuring-gateway).

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    Ви повинні встановити `--set global.platform=openshift` для **кожного** чарту, які ви встановлюєте, ось приклад з чартом `istiod`:

    {{< text syntax=bash >}}
    $ helm install istiod istio/istiod -n istio-system --set profile=ambient --set global.platform=openshift --wait
    {{< /text >}}

    На додачу, ви маєте встановити `istio-cni` та `ztunnel` в простір імен `kube-system`, наприклад:

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/-cni -n kube-system --set profile=ambient --set global.platform=openshift --wait
    $ helm install ztunnel istio/ztunnel -n kube-system --set profile=ambient --set global.platform=openshift --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=openshift-ambient --skip-confirmation
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## Втулки CNI {#cni-plugins}

Наведені нижче конфігурації застосовуються до всіх платформ, якщо використовуються певні {{< gloss "CNI" >}}втулки CNI{{< /gloss >}}:

### Cilium {#cilium}

1. Cilium наразі стандартно проактивно видаляє інші втулки CNI та їх конфігурацію, і його потрібно налаштувати з `cni.exclusive = false`, щоб правильно підтримувати ланцюжки. Див. [документацію Cilium](https://docs.cilium.io/en/stable/helm-reference/) для більш детальної інформації.
2. BPF маскування в Cilium наразі стандартно вимкнено і має проблеми з використанням локальних IP-адрес Istio для перевірки справності Kubernetes. Увімкнення BPF маскування через `bpf.masquerade=true` наразі не підтримується і призводить до того, що в Istio ambient зʼявляються нефункціональні перевірки стану справності podʼів. Стандартна реалізація маскування iptables Cilium повинна продовжувати функціонувати правильно.
3. Завдяки тому, як Cilium керує ідентифікацією вузлів та внутрішніми списками дозволів на рівні вузлів, проби справності можуть бути передані до подів, застосування будь-якої політики default-DENY `NetworkPolicy` в установці Cilium CNI, що лежить в основі Istio, у зовнішньому режимі призведе до блокування проб справності `kubelet` (які стандартно мовчки вилучаються з усіх політик, що застосовуються Cilium). Це повʼязано з тим, що Istio використовує локальну SNAT-адресу для перевірок справності kubelet, про яку Cilium не знає, а Cilium не має можливості вилучити локальні адреси з-під дії політик.

    Це можна вирішити, застосувавши наступну `CiliumClusterWideNetworkPolicy`:

    {{< text syntax=yaml >}}
    apiVersion: "cilium.io/v2"
    kind: CiliumClusterwideNetworkPolicy
    metadata:
      name: "allow-ambient-hostprobes"
    spec:
      description: "Allows SNAT-ed kubelet health check probes into ambient pods"
      enableDefaultDeny:
        egress: false
        ingress: false
      endpointSelector: {}
      ingress:
      - fromCIDR:
        - "169.254.7.127/32"
    {{< /text >}}

    Див. [тікет #49277](https://github.com/istio/istio/issues/49277) та [CiliumClusterWideNetworkPolicy](https://docs.cilium.io/en/stable/network/kubernetes/policy/#ciliumclusterwidenetworkpolicy) для більш детальної інформації.

Коли Cilium використовується для заміни kube-proxy, зверніть увагу на додаткові параметри конфігурації, необхідні для забезпечення правильної роботи з Istio в режимі ambient, описані в [документації Cilium](https://docs.cilium.io/en/stable/network/servicemesh/istio/).
