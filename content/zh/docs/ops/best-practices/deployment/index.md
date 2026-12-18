---
title: Deployment 最佳实践
description: 设置 Istio 服务网格时的最佳实践。
force_inline_toc: true
weight: 10
aliases:
  - /zh/docs/ops/prep/deployment
owner: istio/wg-environments-maintainers
test: n/a
---

我们确定了以下大体原则，以帮助您充分利用 Istio Deployment。
这些最佳实践旨在限制不良配置带来的影响，并使 Deployment 管理变得更加轻松。

## 部署较少的集群 {#deploy-fewer-clusters}

应该在少量的大型集群（而不是大量的小型集群）中部署 Istio。
最好的做法是使用[命名空间租赁](/zh/docs/ops/deployment/deployment-models/#namespace-tenancy)来管理大型集群，
而不是将集群添加到 Deployment 中。按照这种方法，您可以在每个可用区或区域的一两个集群上部署 Istio。

然后，您可以在每个区域或可用区的一个集群上部署控制平面，以提高可靠性。

## 在靠近用户的地方部署集群 {#deploy-clusters-near-your-users}

在全球部署集群，实现**在地理位置上靠近终端用户**。
这有助于降低 Deployment 的延迟。

## 跨多个可用区进行部署 {#deploy-across-multiple-availability-zones}

您的 Deployment 中包含在每个地理区域内**跨多个可用区和区域**的集群。
这种方法可以限制 Deployment {{< gloss "failure domain" >}}故障域{{< /gloss >}}的大小，有助于避免全局故障。

## 运行多个 istiod 副本 {#run-multiple-istiod-replicas}

默认情况下，`istiod` 只部署一个副本。当该副本不可用时（例如在节点腾空或滚动更新期间），
用于 Sidecar 注入的 mutating webhook（`failurePolicy: Fail`）会拒绝所有需要调用该 Webhook 的 Pod 创建请求。
这使单个 `istiod` 副本成为这些 Pod 创建操作的单点故障。

为避免这种情况，请在 `istio/istiod` chart 的 Helm values 覆盖中将 `autoscaleMin` 设置为至少 `2`。
该 chart 默认带有 `autoscaleEnabled: true`，因此由 Horizontal Pod Autoscaler 控制副本数。
将最小值设为 2 可确保在中断期间至少有一个副本保持可用：

{{< text yaml >}}
autoscaleMin: 2
{{< /text >}}

在 `istio/istiod` chart 的 Helm values 覆盖中添加以下内容，以将副本分散到不同的节点和可用区。
对于节点级分离使用 `requiredDuringSchedulingIgnoredDuringExecution`，以保证副本运行在不同的节点上。
如果容量不足，无法调度的 Pod 会暴露出该问题，而不是悄悄把两个副本放在同一个节点上。
对于可用区级的分散使用 `preferredDuringSchedulingIgnoredDuringExecution`，
以避免在可用区数量少于副本数的集群中阻塞调度：

{{< text yaml >}}
affinity:
  podAntiAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
    - labelSelector:
        matchExpressions:
        - key: app
          operator: In
          values:
          - istiod
      topologyKey: kubernetes.io/hostname
    preferredDuringSchedulingIgnoredDuringExecution:
    - weight: 100
      podAffinityTerm:
        labelSelector:
          matchExpressions:
          - key: app
            operator: In
            values:
            - istiod
        topologyKey: topology.kubernetes.io/zone
{{< /text >}}
