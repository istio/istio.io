---
title: 跨网络多主架构的安装 
description: 跨网络、多主架构的 Istio 网格安装。
weight: 30
icon: setup
keywords: [kubernetes,multicluster]
test: yes
owner: istio/wg-environments-maintainers
---

按照本指南，在 `cluster1` 和 `cluster2` 两个集群上，安装 Istio 控制平面，
且将两者均设置为主集群（{{< gloss >}}primary cluster{{< /gloss >}}）。
集群 `cluster1` 在 `network1` 网络上，而集群 `cluster2` 在 `network2` 网络上。
这意味着这些跨集群边界的 Pod 之间，网络不能直接连通。

继续安装之前，请确保完成了[准备工作](/zh/docs/setup/install/multicluster/before-you-begin)中的步骤。

{{< boilerplate multi-cluster-with-metallb >}}

在此配置中，`cluster1` 和 `cluster2` 均监测两个集群 API Server 的服务端点。

跨集群边界的服务负载通过专用的[东西向](https://en.wikipedia.org/wiki/East-west_traffic)网关，
以间接的方式通讯。每个集群中的网关在其他集群必须可以访问。

{{< image width="75%"
    link="arch.svg"
    caption="跨网络的多主集群"
    >}}

## 为 `cluster1` 设置缺省网络 {#set-the-default-network-for-cluster1}

创建命名空间 `istio-system` 之后，我们需要设置集群的网络：

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER1}" get namespace istio-system && \
  kubectl --context="${CTX_CLUSTER1}" label namespace istio-system topology.istio.io/network=network1
{{< /text >}}

## 将 `cluster1` 设为主集群 {#configure-cluster1-as-a-primary}

为 `cluster1` 创建 `istioctl` 配置：

{{< tabset category-name="multicluster-install-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

使用 istioctl 和 `IstioOperator` API 在 `cluster1` 中将 Istio 安装为主节点。

{{< text bash >}}
$ cat <<EOF > cluster1.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    global:
      meshID: mesh1
      multiCluster:
        clusterName: cluster1
      network: network1
EOF
{{< /text >}}

将配置文件应用到 `cluster1`：

{{< text bash >}}
$ istioctl install --context="${CTX_CLUSTER1}" -f cluster1.yaml
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

使用以下 Helm 命令在 `cluster1` 中将 Istio 安装为主节点：

在 `cluster1` 中安装 `base` Chart：

{{< text bash >}}
$ helm install istio-base istio/base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

然后，使用以下多集群设置在 `cluster1` 中安装 `istiod` Chart：

{{< text bash >}}
$ helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER1}" --set global.meshID=mesh1 --set global.multiCluster.clusterName=cluster1 --set global.network=network1
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## 在 `cluster1` 安装东西向网关  {#install-the-east-west-gateway-in-cluster1}

在 `cluster1` 安装专用的
[东西向](https://en.wikipedia.org/wiki/East-west_traffic)网关。
默认情况下，此网关将被公开到互联网上。
生产系统可能需要添加额外的访问限制（即：通过防火墙规则）来防止外部攻击。
咨询您的云服务商，了解可用的选择。

{{< warning >}}
七层负载均衡器会终止 TLS 连接，因此与 `AUTO_PASSTHROUGH` 不兼容，
这可能导致 mTLS 握手失败和 503 错误。请勿使用七层负载均衡器来暴露东西向网关。
{{< /warning >}}

{{< tabset category-name="east-west-gateway-install-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=bash snip_id=install_eastwest_gateway_iop_cluster1 >}}
$ @samples/multicluster/gen-eastwest-gateway.sh@ \
    --network network1 | \
    istioctl --context="${CTX_CLUSTER1}" install -y -f -
{{< /text >}}

{{< warning >}}
如果控制面已经安装了一个修订版，可以在 `gen-eastwest-gateway.sh` 命令中添加
`--revision rev` 标志。
{{< /warning >}}

等待东西向网关被分配外部 IP 地址：

{{< text syntax=bash snip_id=wait_eastwest_gateway_iop_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

使用以下 Helm 命令在 `cluster1` 中安装东西网关：

{{< text syntax=bash snip_id=install_eastwest_gateway_helm_cluster1 >}}
$ helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER1}" --set name=istio-eastwestgateway --set networkGateway=network1
{{< /text >}}

{{< warning >}}
如果控制平面是使用修订版安装的，则必须在 Helm 安装命令中添加
`--set revision=<my-revision>` 标志。
{{< /warning >}}

等待东西向网关被分配外部 IP 地址：

{{< text syntax=bash snip_id=wait_eastwest_gateway_helm_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
{{< /text >}}

{{< /tab >}}
{{< tab name="Gateway API" category-value="gtwapi" >}}

大多数 Kubernetes 集群默认不会安装 Kubernetes Gateway API CRD，
因此在使用 Gateway API 之前，请确保已在 `cluster1` 中安装这些 CRD：

{{< text syntax=bash snip_id=install_gateway_api_crds_cluster1 >}}
$ kubectl get crd gateways.gateway.networking.k8s.io --context="${CTX_CLUSTER1}" &> /dev/null || \
  { kubectl kustomize "github.com/kubernetes-sigs/gateway-api/config/crd?ref={{< k8s_gateway_api_version >}}" | kubectl apply -f - --context="${CTX_CLUSTER1}"; }
{{< /text >}}

使用以下 `Gateway` 定义在 `cluster1` 中安装东西向网关。
`topology.istio.io/network` 标签将该网关标记为多网络网关，
`gateway.istio.io/listener-protocol: auto-passthrough` 选项会让 Istio 按 SNI
路由该监听器，从而将集群服务暴露给其他网络。
`*.local` 主机名将范围限制为集群中的服务：

{{< text syntax="bash yaml" snip_id=install_eastwest_gateway_gtwapi_cluster1 >}}
$ kubectl apply --context="${CTX_CLUSTER1}" -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: eastwestgateway
  namespace: istio-system
  labels:
    topology.istio.io/network: network1
spec:
  gatewayClassName: istio
  listeners:
  - name: tls-passthrough
    hostname: "*.local"
    port: 15443
    protocol: TLS
    tls:
      mode: Passthrough
      options:
        gateway.istio.io/listener-protocol: auto-passthrough
EOF
{{< /text >}}

{{< warning >}}
如果您运行的是带修订版本的 istiod 实例，并且没有设置默认修订版本或标签，
则可能需要在 `Gateway` 清单中添加 `istio.io/rev` 标签。
{{< /warning >}}

Istio 会自动部署该网关，并创建一个以 `Gateway` 资源及其网关类命名的 `Service`。
等待该 Service 被分配外部 IP 地址：

{{< text syntax=bash snip_id=wait_eastwest_gateway_gtwapi_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" get svc eastwestgateway-istio -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
eastwestgateway-istio   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## 开放 `cluster1` 中的服务 {#expose-services-in-cluster1}

虽然此网关在互联网上是公开的，但它背后的服务只能被拥有可信 mTLS 证书、工作负载 ID 的服务访问，
就像它们处于同一网络一样。

{{< tabset category-name="east-west-gateway-install-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

因为集群位于不同的网络中，所以需要在两个集群的东西向网关上开放所有服务（`*.local`）。

{{< text syntax=bash snip_id=expose_services_iop_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

因为集群位于不同的网络中，所以需要在两个集群的东西向网关上开放所有服务（`*.local`）。

{{< text syntax=bash snip_id=expose_services_helm_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

{{< /tab >}}
{{< tab name="Gateway API" category-value="gtwapi" >}}

跳过此步骤。您在 `Gateway` 上配置的 `auto-passthrough` 监听器已经通过东西向网关开放了集群服务。

{{< /tab >}}

{{< /tabset >}}

## 为 `cluster2` 设置缺省网络 {#set-the-default-network-for-cluster2}

命名空间 istio-system 创建完成后，我们需要设置集群的网络：

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER2}" get namespace istio-system && \
  kubectl --context="${CTX_CLUSTER2}" label namespace istio-system topology.istio.io/network=network2
{{< /text >}}

## 将 cluster2 设为主集群 {#configure-cluster2-as-a-primary}

为 `cluster2` 创建 `istioctl` 配置：

{{< tabset category-name="multicluster-install-type-cluster-2" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

使用 istioctl 和 `IstioOperator` API 在 `cluster2` 中将 Istio 安装为主节点。

{{< text bash >}}
$ cat <<EOF > cluster2.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    global:
      meshID: mesh1
      multiCluster:
        clusterName: cluster2
      network: network2
EOF
{{< /text >}}

将配置文件应用到 `cluster2`：

{{< text bash >}}
$ istioctl install --context="${CTX_CLUSTER2}" -f cluster2.yaml
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

使用以下 Helm 命令在 `cluster2` 中将 Istio 安装为主节点：

在 `cluster2` 中安装 `base` Chart：

{{< text bash >}}
$ helm install istio-base istio/base -n istio-system --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

然后，使用以下多集群设置在 `cluster2` 中安装 `istiod` Chart：

{{< text bash >}}
$ helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER2}" --set global.meshID=mesh1 --set global.multiCluster.clusterName=cluster2 --set global.network=network2
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## 在 `cluster2` 安装东西向网关 {#install-the-east-west-gateway-in-cluster2}

仿照上面 `cluster1` 的操作，在 `cluster2` 安装专用于东西向流量的网关。

{{< tabset category-name="east-west-gateway-install-type-cluster-2" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=bash snip_id=install_eastwest_gateway_iop_cluster2 >}}
$ @samples/multicluster/gen-eastwest-gateway.sh@ \
    --network network2 | \
    istioctl --context="${CTX_CLUSTER2}" install -y -f -
{{< /text >}}

等待东西向网关被分配外部 IP 地址：

{{< text syntax=bash snip_id=wait_eastwest_gateway_iop_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

使用以下 Helm 命令在 `cluster2` 中安装东西网关：

{{< text syntax=bash snip_id=install_eastwest_gateway_helm_cluster2 >}}
$ helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER2}" --set name=istio-eastwestgateway --set networkGateway=network2
{{< /text >}}

{{< warning >}}
如果控制平面是使用修订版安装的，则必须在 Helm 安装命令中添加
`--set revision=<my-revision>` 标志。
{{< /warning >}}

等待东西向网关被分配外部 IP 地址：

{{< text syntax=bash snip_id=wait_eastwest_gateway_helm_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
{{< /text >}}

{{< /tab >}}
{{< tab name="Gateway API" category-value="gtwapi" >}}

与上面的 `cluster1` 相同，请确保已在 `cluster2` 中安装 Kubernetes Gateway API CRD：

{{< text syntax=bash snip_id=install_gateway_api_crds_cluster2 >}}
$ kubectl get crd gateways.gateway.networking.k8s.io --context="${CTX_CLUSTER2}" &> /dev/null || \
  { kubectl kustomize "github.com/kubernetes-sigs/gateway-api/config/crd?ref={{< k8s_gateway_api_version >}}" | kubectl apply -f - --context="${CTX_CLUSTER2}"; }
{{< /text >}}

然后，使用以下 `Gateway` 定义安装东西向网关：

{{< text syntax="bash yaml" snip_id=install_eastwest_gateway_gtwapi_cluster2 >}}
$ kubectl apply --context="${CTX_CLUSTER2}" -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: eastwestgateway
  namespace: istio-system
  labels:
    topology.istio.io/network: network2
spec:
  gatewayClassName: istio
  listeners:
  - name: tls-passthrough
    hostname: "*.local"
    port: 15443
    protocol: TLS
    tls:
      mode: Passthrough
      options:
        gateway.istio.io/listener-protocol: auto-passthrough
EOF
{{< /text >}}

等待为网关生成的 Service 被分配外部 IP 地址：

{{< text syntax=bash snip_id=wait_eastwest_gateway_gtwapi_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" get svc eastwestgateway-istio -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
eastwestgateway-istio   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## 开放 `cluster2` 中的服务 {#expose-services-in-cluster2}

{{< tabset category-name="east-west-gateway-install-type-cluster-2" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

仿照上面 `cluster1` 的操作，通过东西向网关开放服务。

{{< text syntax=bash snip_id=expose_services_iop_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

仿照上面 `cluster1` 的操作，通过东西向网关开放服务。

{{< text syntax=bash snip_id=expose_services_helm_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

{{< /tab >}}
{{< tab name="Gateway API" category-value="gtwapi" >}}

与上面的 `cluster1` 相同，跳过此步骤。您在 `Gateway` 上配置的
`auto-passthrough` 监听器已经通过东西向网关开放了集群服务。

{{< /tab >}}

{{< /tabset >}}

## 启用端点发现 {#enable-endpoint-discovery}

在 `cluster2` 中安装一个提供 `cluster1` API Server 访问权限的远程 Secret。

{{< text bash >}}
$ istioctl create-remote-secret \
  --context="${CTX_CLUSTER1}" \
  --name=cluster1 | \
  kubectl apply -f - --context="${CTX_CLUSTER2}"
{{< /text >}}

在 `cluster1` 中安装一个提供 `cluster2` API Server 访问权限的远程 Secret。

{{< text bash >}}
$ istioctl create-remote-secret \
  --context="${CTX_CLUSTER2}" \
  --name=cluster2 | \
  kubectl apply -f - --context="${CTX_CLUSTER1}"
{{< /text >}}

**恭喜!** 您在跨网络多主架构的集群上，成功的安装了 Istio 网格。

## 后续步骤 {#next-steps}

现在，您可以[验证此次安装](/zh/docs/setup/install/multicluster/verify)。

## 清理 {#cleanup}

如果使用 Gateway API 安装了东西向网关，请先删除 `Gateway` 资源。
如果使用 Helm 安装 Istio，也请跳过下面的 `helm delete istio-eastwestgateway` 命令：

{{< text syntax=bash snip_id=delete_eastwest_gateways_gtwapi >}}
$ kubectl delete gtw eastwestgateway -n istio-system --context="${CTX_CLUSTER1}"
$ kubectl delete gtw eastwestgateway -n istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

使用与安装 Istio 相同的机制（istioctl 或 Helm）从
`cluster1` 和 `cluster2` 中卸载 Istio。

{{< tabset category-name="multicluster-uninstall-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

在 `cluster1` 中卸载 Istio：

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall --context="${CTX_CLUSTER1}" -y --purge
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

在 `cluster2` 中卸载 Istio：

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall --context="${CTX_CLUSTER2}" -y --purge
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

从 `cluster1` 中删除 Istio Helm 安装：

{{< text syntax=bash snip_id=cleanup_helm_cluster1 >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER1}"
$ helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER1}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

从 `cluster1` 中删除 `istio-system` 命名空间：

{{< text syntax=bash snip_id=delete_istio_system_cluster1 >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

从 `cluster2` 中删除 Istio Helm 安装：

{{< text syntax=bash snip_id=cleanup_helm_cluster2 >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

从 `cluster2` 中删除 `istio-system` 命名空间：

{{< text syntax=bash snip_id=delete_istio_system_cluster2 >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

（可选）删除 Istio 安装的 CRD：

删除 CRD 会永久删除您在集群中创建的所有 Istio 资源。
要删除集群中安装的 Istio CRD，请执行以下操作：

{{< text syntax=bash snip_id=delete_crds >}}
$ kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
$ kubectl get crd -oname --context "${CTX_CLUSTER2}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

（可选）如果您为本指南安装了 Kubernetes Gateway API CRD，并且不再需要这些 CRD，
请将其一并删除：

{{< text syntax=bash snip_id=delete_gateway_api_crds >}}
$ kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'gateway.networking.k8s.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
$ kubectl get crd -oname --context "${CTX_CLUSTER2}" | grep --color=never 'gateway.networking.k8s.io' | xargs kubectl delete --context "${CTX_CLUSTER2}"
{{< /text >}}
