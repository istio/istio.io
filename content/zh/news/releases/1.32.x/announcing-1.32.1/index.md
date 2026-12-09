---
title: 发布 Istio 1.32.1
linktitle: 1.32.1
subtitle: 补丁发布
description: Istio 1.32.1 补丁发布。
publishdate: 2026-12-02
release: 1.32.1
aliases:
    - /zh/news/announcing-1.32.1
---

此版本包含安全修复和错误修复，以提升健壮性。
本发行说明描述了 Istio 1.32.0 和 Istio 1.32.1 之间的区别。

{{< relnote >}}

## 安全更新 {#security-update}

有关更多信息，请参阅
[ISTIO-SECURITY-2026-010](/zh/news/security/istio-security-2026-010)。

### Istio CVE {#istio-cves}

- __[CVE-2026-145368](https://nvd.nist.gov/vuln/detail/CVE-2026-145368) / [GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (CVSS score 8.6, High)：
  xDS NACK 针对数据流从未订阅的类型时，会导致 istiod 解引用空的 watched resource 并退出。
  此请求在端口 15010 上不需要凭据，在端口 15012 上也不需要有效的工作负载身份；
  重复发送该请求会使控制平面持续不可用，影响整个网格的配置分发、证书签发以及注入和验证 Webhook。
  state-of-the-world 和 delta ADS 两种路径现已修复。
  **致谢**：此漏洞由 [@ryu11235](https://github.com/ryu11235) 发现并报告。
- __[CVE-2026-145366](https://nvd.nist.gov/vuln/detail/CVE-2026-145366) / [GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (CVSS score 8.2, High)：
  当 Istio 使用会将 CSR 主题备用名称复制到所签发证书中的外部签名器时，
  工作负载可能获得一份同时包含其真实身份和编码错误 SAN 中隐藏的第二个身份的证书。
  istiod 会将该工作负载验证为另一个服务账户；根据该账户的 RBAC 权限，
  这可能通过 SDS 泄露其他命名空间的 TLS 私钥，并在文档所示的 `istio-csr` 布局中泄露网格 CA 签名密钥。
  SAN 解析现在只接受编码正确的条目，istiod 也只从已验证证书的 URI SAN 获取对等证书身份。
  **致谢**：此漏洞由 OpenAI Security Research 的 Dave Aitel 发现并报告。
- __[CVE-2026-145372](https://nvd.nist.gov/vuln/detail/CVE-2026-145372) / [GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (CVSS score 7.7, High)：
  禁用 Kubernetes Gateway API 支持（`PILOT_ENABLE_GATEWAY_API=false`）时，
  具有命名空间级权限的用户可以通过向网格工作负载 Pod 添加
  `gateway.networking.k8s.io/gateway-name` 标签，或创建 TLS `credentialName` 引用其他命名空间
  `Secret` 的 Istio `Gateway`，使 istiod 持续崩溃重启。
  现在，当 Gateway API 控制器尚未初始化时会跳过 `InferencePool` `ExtProc` 查询，
  并拒绝跨命名空间 Secret 引用。
  **致谢**：此漏洞由 [Marco Cadetg](https://github.com/domcyrus) 发现并报告。
- __[CVE-2026-145370](https://nvd.nist.gov/vuln/detail/CVE-2026-145370) / [GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (CVSS score 7.7, High)：
  istiod 读取 JWKS 和 OpenID discovery 响应时没有大小限制。
  能够创建或更新 `RequestAuthentication` 的主体可以将其 `jwksUri` 或 issuer
  指向返回任意大响应的端点，使 istiod 因 OOM 被终止并中断整个网格的配置分发。
  现在，istiod 会拒绝大于 `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES`（默认为 1 MiB）
  的 JWKS 或 OpenID discovery 响应。
  **致谢**：此漏洞由 [@Reload3d](https://github.com/Reload3d) 发现并报告。
- __[CVE-2026-145371](https://nvd.nist.gov/vuln/detail/CVE-2026-145371) / [GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (CVSS score 7.7, High)：
  能够在已加入 waypoint 的命名空间中创建 `ServiceEntry` 的用户，可以通过没有端点的
  `DNS` 或 `DNS_ROUND_ROBIN` `ServiceEntry` 使 istiod 崩溃，
  导致整个网格的控制平面拒绝服务。
  现在会跳过此类集群。
  **致谢**：此漏洞由 [@Kuromesi](https://github.com/Kuromesi) 发现并报告。
- __[CVE-2026-145367](https://nvd.nist.gov/vuln/detail/CVE-2026-145367) / [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (CVSS score 6.8, Moderate)：
  在 Ambient 模式下，ztunnel 未强制执行 `trustDomains`、`notTrustDomains` 和
  `source.trustDomain` 等字段或条件，也未在 `principals`、`notPrincipals` 和
  `source.principal` 条件中展开信任域别名。因此，`DENY` 策略可能失效，
  `ALLOW` 策略则可能放行本应排除的身份。Sidecar 和 waypoint 代理不受影响。
  ztunnel 现在会强制执行这些限制，因此使用它们的 `ALLOW` 和 `DENY` 策略可能匹配更多或更少流量。
  对于 ztunnel 无法按原规则执行的限制，例如 `principals` 与 `trustDomains` 组合时，
  principal 为通配符或都不属于这些信任域，或者存在非 `*` 或单个尾随通配符的其他通配符，
  `ALLOW` 规则会被忽略，`DENY` 规则则可能拒绝比要求更多的流量，包括其作用域内的全部流量。
  升级前请检查这些 `AuthorizationPolicy`，升级后请检查其状态。
  **致谢**：此漏洞由 [Kadirhan Emre Memis](https://github.com/kassvl) 发现并报告。
- __[CVE-2026-145369](https://nvd.nist.gov/vuln/detail/CVE-2026-145369) / [GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (CVSS score 6.4, Moderate)：
  Istio 资源可能携带预留供内部使用的
  `internal.istio.io/gateway-semantics` 和 `internal.istio.io/service-account-name` 注解，
  从而改变验证行为或提升权限。现在验证会拒绝这些注解，istiod 从集群读取资源时也会忽略它们。
  已包含这两个注解的资源在下次更新时将无法通过验证。
  **致谢**：此漏洞由 [Maoyi Xie](https://github.com/maoyixie) 发现并报告。

### 其他 Istio 安全修复 {#other-istio-security-fixes}

- **修复** Istio CA 的可信节点冒充路径（`CA_TRUSTED_NODE_ACCOUNTS`）
  接受任意 SPIFFE 信任域中的冒充身份，而不是仅接受网格配置的信任域。
  **致谢**：此问题由 eric-owo 报告。

## 升级注意事项 {#upgrade-notice}

升级到 1.32.1 之前：

- **Ambient 模式**：检查使用信任域字段或 principal 的 `AuthorizationPolicy`。
  它们现在可能匹配更多或更少的流量，包括拒绝更多流量。升级后请检查其状态。
- **JWKS**：大于 1 MiB 的响应会被拒绝。如果您的响应更大，请调整
  `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES`。
- **内部注解**：从 Istio 资源中移除 `internal.istio.io/gateway-semantics` 和
  `internal.istio.io/service-account-name`。

## 变更 {#changes}

- **更新** Gateway API 版本从 `1.6.1` 更新为 `1.7.0`。
  在 `v1.7.0` 中，实验性的 `XBackend` 资源将 `spec.port.port` 替换为 `spec.port.number`，
  并将状态字段 `parents` 重命名为 `ancestors`。Istio 现在会读写新字段。
- **新增** 实验性且默认禁用的 CNI 选项 `AMBIENT_ENABLE_HOST_PROBE_LOCAL_ROUTE`，
  用于兼容 Ambient 健康探针与绕过主机 netfilter 的 Cilium BPF 主机路由配置。
  探针响应必须到达主机内核 conntrack 才能反转 Istio 的探针 SNAT。
  此选项会为 IPv4 和已启用的 IPv6 探针 SNAT 地址安装精确的本地路由，使兼容的
  Cilium datapaths 将响应传递到主机栈。这需要 FIB 查找和本地目标回退；
  使用 `ENABLE_SKIP_FIB` 的 Cilium 配置无法仅靠这些路由修复，Sidecar 探针处理不变。
- **新增** CNI agent 的 `AMBIENT_RECONCILE_ENROLLMENT_INTERVAL`（默认禁用）。
  设置后，agent 会定期重新检查每个已加入 Pod 的网络命名空间，以覆盖 Pod 更新未报告的漂移：
  Pod IP 不变但网络命名空间被替换，以及添加事件未成功通知 agent。
  （[Issue #61182](https://github.com/istio/istio/issues/61182)）
- **修复** 禁用 `AMBIENT_ENABLE_MULTI_NETWORK` 时，waypoint 仍配置双重 HBONE 资源的问题。
  （[Issue #61728](https://github.com/istio/istio/issues/61728)）
- **修复** istiod 在启动时未找到 TLS 证书且 `PILOT_CERT_PROVIDER`
  与已知提供商不匹配时停止监视证书的问题。现在，cert-manager `istio-csr` 等外部来源稍后创建证书时，
  istiod 无需重启即可获取，并在成功后提供安全发现服务（端口 15012）。
  （[Issue #62309](https://github.com/istio/istio/issues/62309)）
- **修复** Ambient waypoint 和网关继续通过已失效的 HBONE 连接向已消失的 Pod 发送请求的问题。
  现在会在这些出站连接上发送 HTTP/2 keepalive ping。
  （[Issue #62334](https://github.com/istio/istio/issues/62334)）
- **修复** Pod 已将 `k8s.v1.cni.cncf.io/networks` 设置为空 JSON 列表（`[]`）时，
  Sidecar 注入会生成无效注解的问题。（[Issue #62653](https://github.com/istio/istio/issues/62653)）
- **修复** istiod 重启后，在包含大量 `ServiceEntry` 资源的网格中，
  使用 `resolution: DNS` 的 `ServiceEntry` 主机集群可能从每个代理配置中消失，
  导致请求返回 `503 cluster_not_found`，直到出现无关配置变更或代理重连。
  （[Issue #62998](https://github.com/istio/istio/issues/62998)）
- **修复** Ambient Pod 在网络命名空间被替换后仍处于网格外的问题。
  此类 Pod 的 UID 不变，因此不会产生添加或删除事件，但其重定向规则和 ztunnel 代理仍留在旧命名空间中，
  使 Pod 在剩余生命周期内没有流量重定向且不受自身授权策略保护。
  CNI agent 现在会在已加入 Pod 的 IP 变化时重新检查命名空间，并在不匹配时重新加入。
  （[Issue #61182](https://github.com/istio/istio/issues/61182)）
- **修复** 启用 `ENABLE_CLUSTER_TRUST_BUNDLE_API` 时，`global.trustBundleName`
  未应用到 `ClusterTrustBundle` 名称的问题。此前，注入的工作负载和 ztunnel 会引用 istiod
  未创建的信任包，导致 Pod 无法启动。
- **修复** `istio-cni` 与 Antrea 等链式 CNI（这些 CNI 会复制 `istio-cni` 写入的 CNI 配置）
  的兼容性。启用 `istioOwnedCNIConfig` 时，`istio-cni` 现在会跟踪链接在自身之前的配置，
  而不是将其闲置到重启后，从而确保该 CNI 的网络策略得到执行。
  未启用 `istioOwnedCNIConfig` 时，`istio-cni` 会再次将自身添加到启动时检测到的配置之前所写的
  CNI 配置中，而不是只记录警告，使新 Pod 跳过 `istio-cni` 插件。
  `istio-cni` 现在会在重写 CNI 配置时发出 `close_write` 事件，使该 CNI 接收变化；
  已是最新的配置不会被重写，仅在需要时修正文件模式。
  卸载时，会从仍列出 `istio-cni` 的所有配置中移除它。
- **修复** 仍在关闭的 `istio-cni` node agent 被替换后（例如强制删除），
  会删除替代 agent 的插件 socket、ztunnel socket、主机 ipset 和 CNI 配置的问题。
  此前，在 `istio-cni` 重启前节点上无法启动新的 Ambient Pod，而 agent 仍报告 Ready。
- **修复** 推送期间，当 `Service` 端点切换到不同服务账户的工作负载时发生的瞬时
  `CERTIFICATE_VERIFY_FAILED`（`SAN matcher`）错误。现在 istiod 不会发送其身份尚未被集群 SAN
  列表允许的端点，后续推送会同时发送两者。
- **修复** `istio-ca-crl` `ConfigMap` 未挂载到 waypoint、Gateway API 网关和注入网关的问题，
  Sidecar 原先已挂载该 ConfigMap。（[Issue #63021](https://github.com/istio/istio/issues/63021)）
- **修复** 多个监听器集为同一端口附加不同名称的监听器时，istiod 反复重命名网关 `Service` 端口的问题。
  现在，无关的监听器集变更不会触发 `Service` 更新。
- **修复** HBONE 建立期间连接过早就绪、可能阻止配置的 `connect-failure`
  重试处理 Ambient 工作负载滚动更新期间连接拒绝的问题。
  在 `proxyMetadata` 中设置 `ISTIO_META_ENABLE_HBONE_CONNECT_WAIT: "true"`，
  可将应用连接就绪状态延迟到收到 CONNECT 接受响应。此修复支持 Sidecar、waypoint 和入口网关上的单 HBONE，
  以及 waypoint 和入口网关原生发起的双 HBONE。CONNECT 4xx 响应会向 HTTP 客户端返回相同状态且不重试，
  但 CONNECT 401 会返回 403，同时在诊断信息中保留 401。
  此设置要求代理包含 `envoy.transport_sockets.istio_hbone` 和 `envoy.upstreams.istio_hbone` 扩展。
  istiod 会忽略未报告这两个扩展的代理上的该设置并记录警告。
  （[Issue #58514](https://github.com/istio/istio/issues/58514)）
- **修复** 无头 `Service` 或 `DestinationRule` 使用 `PASSTHROUGH` 负载均衡器的 `Service`
  的自动 mTLS 推断模式发生变化时，CDS 未更新的问题。
  该模式依赖所有集群中的端点，因此端点出现、消失或 TLS 模式变化时会重新计算。
- **修复** `InferencePool` ext_proc gRPC 调用将 Envoy 集群名作为 `:authority` 标头发送的问题。
  按 RFC 9113 验证 `:authority` 的端点选择器（例如使用 `h2` 构建的 HTTP/2 服务）
  会以 `PROTOCOL_ERROR` 拒绝 `outbound|9002||<epp>.<ns>.svc.cluster.local`，
  导致通过该池的所有请求均返回 500。现在网关会发送端点选择器服务的 FQDN。
- **修复** Ambient 多集群竞态问题：远程集群凭据更新后，istiod 可能在重启前继续使用旧状态构建部分配置。
- **修复** 节点的拓扑标签（`topology.kubernetes.io/region`、`topology.kubernetes.io/zone`、
  `topology.istio.io/subzone`）变化，或节点删除后使用不同标签重新添加时 locality 未更新的问题。
  该节点上 Pod 的端点（包括手动管理的 `EndpointSlices` 和 `ServiceEntry` `workloadSelector`
  工作负载中的 Pod）以及节点上 Sidecar 的 locality 现在无需等待重连或无关更新即可使用新的值。
- **修复** Istio 发布镜像和示例的默认注册表为 `docker.io/istio`、
  OCI Helm Chart 为 `ghcr.io/istio/release`，因为 `registry.istio.io/release` 即将停用。
  测试和开发镜像注册表不变。（[Issue #61467](https://github.com/istio/istio/issues/61467)）
- **修复** 代理使用元数据提供的客户端证书时
  （`ISTIO_META_TLS_CLIENT_CERT_CHAIN`/`TLS_CLIENT_ROOT_CERT`），
  上游双向 TLS 连接丢弃 `DestinationRule` 的 `ClientTLSSettings` 中配置的 `caCrl`（CRL）的问题。
  此前，这些连接会静默跳过证书吊销检查。
- **修复** 使用 OpenTelemetry 和 Datadog 时 waypoint tracing 将 span 归因到 waypoint
  代理 service-cluster 名称的回归问题。现在再次归因到目标服务的完全限定主机名；
  使用 `serviceAttributeEnrichment: OTEL_SEMANTIC_CONVENTIONS` 的 OpenTelemetry 提供商行为不变。
  （[Issue #62981](https://github.com/istio/istio/issues/62981)）
- **优化** Pod 标签变化时 istiod 的端点处理：现在仅重建包含变更 Pod 的 `EndpointSlices`，
  降低具有大量端点的 `Services` 的 CPU 使用量和内存分配。
