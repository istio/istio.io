---
title: "增强服务网格故障排查：Kiali 如何帮助您诊断代理问题"
description: Kiali v2.34 可显示工作负载和 waypoint 上的 Envoy 内存压力，分析可能原因，并将诊断与历史健康状况和 AI 辅助调查关联起来。
publishdate: 2026-11-19
attribution: "Josune Córdoba; Translated by Wilson Wu (DaoCloud)"
keywords: [istio, kiali, envoy, observability, troubleshooting, ambient, waypoint]
---

要保持服务网格健康，就需要在问题表现为请求失败或重启循环之前将其发现。
[Kiali](https://kiali.io/) 一直帮助您可视化流量和配置；从 Kiali v2.34 开始，
故障排查功能进一步增强，能够突出显示 `istio-proxy` 的内存压力，
并在代理仍然健康时指导您采取下一步措施。

在 Istio 的传统 Sidecar 模型中，该代理是 [Envoy](https://www.envoyproxy.io/)：
注入的 `istio-proxy` 容器代表您的应用运行 Envoy。
入口网关和 Ambient waypoint 使用相同的 Envoy 数据平面。
除非特别提到 Ambient `ztunnel`（它是独立组件），否则本文中的 `proxy`、
`sidecar` 和 `istio-proxy` 都是指该 Envoy 进程。

Envoy 的高内存使用量在生产环境中很容易被忽视。
在 Pod 达到限制或被 kubelet 驱逐之前，如果您没有查看正确的仪表板，
可能不会发现任何异常。Kiali 增加了工作负载级内存指示器，
可在代理接近限制时发出警告：

{{< image width="90%" link="./envoy-indicator-workload-details.png" caption="工作负载详情页面上的 Envoy 指示器" >}}

通过该指示器，您可以直接跳转到专门的 Envoy 概览页面。
Kiali 会在该页面汇总配置和性能信号、突出潜在的内存瓶颈，
并关联相关趋势，以便您决定应缩小配置范围、调整限制，
还是在内存问题演变为中断前解决负载问题。

{{< image width="50%" link="./envoy-tooltip-degraded-state.png" caption="Envoy 提示信息中显示的内存状态退化可能原因" >}}

## Envoy 概览内部 {#inside-the-envoy-overview}

Envoy Overview 标签页是一个专注的仪表板：其中包括配置摘要、
横幅中基于阈值的状态，以及回答实际问题“这个代理为什么使用这么多内存？”的图表。
当内存较高时，Kiali 会将情况分类为以下指导类别之一：

- **大型配置**：繁重的动态配置（大量集群、监听器或路由），
  通常可以使用 Istio 的[配置范围](/zh/docs/ops/configuration/mesh/configuration-scoping/)来减少。
- **活跃流量过高**：代理正在处理大量实时请求或连接。

{{< image width="90%" link="./envoy-overview-tab.png" caption="包含内存状态和上下文的 Envoy Overview 标签页" >}}

### 如何计算内存状态 {#how-memory-status-is-calculated}

当工作负载中内存压力最大的 Pod，在所选时间范围内的 istio-proxy 峰值内存超过警告阈值时，
Kiali 会将内存标记为高。Kiali 优先使用容器工作集指标；
如果这些指标不可用，则回退到 Envoy 已分配内存。
限制按 Pod 进行评估，使用 Sidecar 注解和/或 `container_spec_memory_limit_bytes`。

当设置了代理内存限制时（例如在 [waypoint 代理](/zh/docs/ambient/overview/#waypoint-proxies)上），
警告阈值是该限制的 70%。如果没有设置限制，Kiali 会使用固定默认值，
Sidecar 与网关和 waypoint 的默认值不同。

警告仅表示内存高于阈值。“配置”与“流量”等标签来自独立的提示信息
（集群数量、请求速率、连接数和字节速率）；它们不会改变底层的内存计算。

### 大型 Envoy 配置 {#large-envoy-configuration}

如果内存高于阈值，且活动集群数量超过大型配置限制（Sidecar 为 100，
网关和 waypoint 为 150），这通常与更高的代理内存相关。
当流量不繁忙时，Kiali 会将配置视为可能的驱动因素。

{{< image width="90%" link="./large-envoy-configuration-clusters.png" caption="大量活动集群可能导致代理内存过高" >}}

### 活跃流量 {#active-traffic}

如果内存高于阈值，并且至少出现一个“繁忙”信号，Kiali 会将重点转向负载。
繁忙大致意味着 ≥ 100 个 HTTP 请求/秒、≥ 10 个活动连接（当 Kiali 能够测量时），
或 ≥ 256 KiB/秒的 TCP 字节量（通常适用于 waypoint）。
当集群占用空间已经较大时，任何繁忙信号都会将标签偏向流量；
当占用空间较小时，繁忙流量是归因于负载而非配置的主要原因。

{{< image width="90%" link="./high-traffic-proxy-memory.png" caption="高流量速率可能导致代理内存过高" >}}

### 原因不明确时 {#when-the-cause-is-unclear}

内存可能偏高，但配置占用不大，也没有达到任何繁忙阈值，或者内存指标可能缺失。
在这些情况下，界面仍会显示内存升高，但分类保持中性。

这些标签只是指导，而不是最终的根因结论。v2.34 中的阈值无法配置；
如果您需要为自己的环境调整限制，请向
[Kiali 社区](https://github.com/kiali/kiali/issues)提供反馈。

### 内存与连接图表 {#memory-vs-connections-chart}

Envoy Overview 图表会随时间绘制 istio-proxy 工作集和 Envoy 已分配内存。
设置内存限制时，图表还会显示限制和 70% 警告线。
右侧坐标轴显示同一时间范围内的活动连接数，以便将内存增长与负载关联起来。

## Ambient 网格和 waypoint 代理 {#ambient-mesh-and-waypoint-proxies}

在 Ambient 模式下，工作负载不会运行 Sidecar，因此您不会在应用 Pod 上看到 Envoy 内存指示器。
Kiali 仍会为 waypoint 代理提供相同的诊断功能；这些代理可能承载较高的
L4（以及特定 L7）负载，并需要准确的容量信号。

{{< image width="90%" link="./waypoint-envoy-overview.png" caption="waypoint 代理的 Envoy Overview" >}}

waypoint 更依赖 L4 指标，并因预期负载更高而使用不同的流量阈值：

- **Sidecar 和网关**：分类优先考虑 HTTP 请求/秒；如果 HTTP 流量为零但存在 TCP 字节，
  则使用字节速率。
- **waypoint**：始终使用 TCP 字节速率对流量进行分类，因为 waypoint 通常在 L4 运行，
  下游 HTTP 统计信息可能不存在；Istio TCP 指标（以及可用时的 HTTP 指标）可填补这一空白。

从 Kiali v2.34 开始提供这些内存诊断功能。

## 深入调查 {#deep-dive-investigations}

除了代理内存可见性之外，v2.34 还改进了随时间调查网格问题的方式。
启用健康指标存储后，Kiali 最多可保留工作负载、应用、服务和命名空间七天的历史健康状况。
您可以从诊断概览重放图历史记录，或跳转到相关日志、链路追踪和指标。

{{< image width="90%" link="./health-status-ribbon.png" caption="带有历史上下文的健康状态栏" >}}

启用 [Kiali assistant](https://kiali.io/docs/ai/kiali-chatbot/) 后，
您可以针对特定时间窗口运行基于提示的分析。
这在关联内存峰值与部署或流量变化时非常有用。

{{< image width="30%"
    link="./kiali-ai-investigation-prompt.png"
    caption="一键式提示可启动 AI 辅助调查"
>}}

借助这些功能，Kiali 可以帮助您尽早发现代理性能问题，
并提供更快解决服务网格问题所需的上下文，无论您运行的是传统 Sidecar、网关还是 Ambient waypoint。

_本文的一个版本最初发布在 [Medium 上的 Kiali 博客](https://medium.com/kialiproject/enhanced-mesh-troubleshooting-how-kiali-can-help-you-diagnose-proxy-issues-1f4e65104c40)。
请在那里关注我们，以获取更频繁的更新。_
