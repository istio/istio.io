---
title: 发布 Istio 1.31.6
linktitle: 1.31.6
subtitle: 补丁发布
description: Istio 1.31.6 补丁发布。
publishdate: 2026-12-17
release: 1.31.6
aliases:
    - /zh/news/announcing-1.31.6
---

此版本包含安全修复和错误修复，以提升健壮性。
本发行说明描述了 Istio 1.31.5 和 Istio 1.31.6 之间的区别。

{{< relnote >}}

## 安全更新 {#security-update}

有关更多信息，请参阅
[ISTIO-SECURITY-2026-011](/zh/news/security/istio-security-2026-011)。

### Istio CVE {#istio-cves}

- __[GHSA-9437-hqf7-89h4](https://github.com/istio/istio/security/advisories/GHSA-9437-hqf7-89h4)__ (CVSS score 8.6, High)：
  istiod 会长期保留 xDS 客户端报告的 `ISTIO_VERSION`，客户端可借此发送大量唯一值耗尽内存。
  istiod 现在会拒绝长度超过 256 个字符的 `ISTIO_VERSION`，
  将 `pilot_xds` 指标的 `version` 标签限制为合理版本字符串，
  并且不再跟踪没有连接客户端的版本。
  **致谢**：此漏洞由 [Micah Nagel](https://github.com/mjnagel) 发现并报告。
- __[GHSA-232f-jhpg-rvj4](https://github.com/istio/istio/security/advisories/GHSA-232f-jhpg-rvj4)__ (CVSS score 8.2, High)：
  ztunnel 接受了编码错误的 `SubjectAltName` 条目，可能导致冒充其他工作负载身份。
  这是 GHSA-jjv7-h974-mjch 在 ztunnel 中的对应问题；ztunnel 现在只接受编码正确的 SAN 条目。
  **致谢**：此漏洞由 OpenAI Security Research 的 Dave Aitel 发现并报告。
- __[GHSA-6v6w-3mxm-pq9g](https://github.com/istio/istio/security/advisories/GHSA-6v6w-3mxm-pq9g)__ (CVSS score 6.8, Moderate)：
  Ambient 模式下，带有空 `selector: {}` 的 `PeerAuthentication` 或
  `AuthorizationPolicy` 会被静默忽略。如此编写的网格级或命名空间级策略会失效，
  因而不会要求 `STRICT` mTLS，也不会应用鉴权规则。
  现在，带有空 `selector: {}` 的策略与未设置 selector 的策略行为相同，
  应用于整个命名空间；位于根命名空间时则应用于整个网格。
  **致谢**：此漏洞由 [Hüseyin Tunay Çelik](https://github.com/Tunaycel) 发现并报告。
- __[GHSA-5fmr-m6jq-h632](https://github.com/istio/istio/security/advisories/GHSA-5fmr-m6jq-h632)__ (CVSS score 6.3, Moderate)：
  多集群安装中，经过认证的代理可以声明其他集群的 `CLUSTER_ID` 并通过 SDS 获取其
  `kubernetes://` Secret。现在 istiod 会拒绝声明的 `CLUSTER_ID`
  与已验证调用者集群不匹配的 xDS 连接，从而避免绕过 GHSA-gf6w-6mxv-5fj4 的修复。

### 其他 Istio 安全修复 {#other-istio-security-fixes}

- **修复** [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)
  / CVE-2026-145367 的修复缺口；此前，使用 `source.trustDomain` 条件的 `DENY`
  `AuthorizationPolicy` 仍未被 ztunnel 强制执行。
- **修复** istiod 获取解析到回环地址的 `RequestAuthentication` `jwksUri`。
  由于 istiod 在服务端获取 JWKS，回环 `jwksUri` 原先可以访问 istiod Pod 上信任 localhost
  调用者的端点，例如 istiod 自身的调试端点。现在拨号层默认阻止回环地址；
  设置 `BLOCK_LOOPBACK_IN_JWKS_URIS=false` 可恢复旧行为。
  私有地址仍然可访问，并可通过 `BLOCKED_CIDRS_IN_JWKS_URIS` 阻止。
  **致谢**：此问题由 Kai Martin（`kg3n`）报告。
- **修复** WASM 模块 tar 条目的声明大小未设上限便被用于内存分配，
  从而允许模块服务器使 `istio-agent` 崩溃或耗尽其内存的问题。
- **修复** Ambient 模式下，在网格级 `STRICT` 策略中，工作负载和命名空间
  `PeerAuthentication` 均未设置模式且工作负载 `PeerAuthentication` 的某个端口
  使用 `PERMISSIVE` 或 `DISABLE` 时，
  工作负载可能失去所有端口 `STRICT` mTLS 的问题。

## 升级注意事项 {#upgrade-notice}

升级到 1.31.6 之前：

- **Ambient 模式策略**：使用空 `selector: {}` 的 `PeerAuthentication` 和
  `AuthorizationPolicy` 此前会被忽略，现在会生效。升级前请检查此类策略。
- **ztunnel `DENY` 策略**：ztunnel 现在仅基于包含 HTTP 属性的
  `DENY` `AuthorizationPolicy` 规则中的 L4 属性执行这些规则，
  这比请求的限制更严格，因此升级后此前允许的流量可能被拒绝。
  该变更会在每个节点升级 ztunnel 时生效。要按原样执行 HTTP 属性，
  请将策略绑定到 waypoint 代理。
- **JWKS**：解析到回环地址的 `jwksUri` 现在默认被阻止；
  设置 `BLOCK_LOOPBACK_IN_JWKS_URIS=false` 可恢复旧行为。
- **ztunnel 证书**：ztunnel 现在会拒绝不包含且仅包含一个有效 URI SAN 的对等证书。
  如果使用外部签名器，请在升级前检查其签发的证书。

## 变更 {#changes}

- **新增** 支持生成 ECDSA 自签名 Istio CA 根证书。
  在 Istiod 上将 `CITADEL_SELF_SIGNED_CA_ECC_CURVE` 设置为 `P256` 或 `P384`，
  即可选择生成新根密钥时使用的曲线；默认为 RSA。
  Istiod 在加载或续期自签名 CA 时会复用现有根密钥。
- **改进** ztunnel 默认优先使用混合后量子密钥交换 `X25519MLKEM768`。
  此前，除非设置 `COMPLIANCE_POLICY=pqc`，ztunnel 之间的连接仍会选择 `X25519`。
- **修复** Kubernetes 1.36 上托管网关部署控制器停滞的问题。
  写入控制器版本注解失败不再阻止渲染和应用网关 `Deployment` 与 `Service`。
  （[Issue #61940](https://github.com/istio/istio/issues/61940)）
- **修复** 启用 `AMBIENT_ENABLE_AWS_BRANCH_ENI_PROBE` 时，
  AWS EKS Pod 安全组环境中的 Ambient Pod 会丢弃 `hostPort` 流量的问题。
  `istio-cni` 为 branch ENI Pod 添加的 IP 规则现在仅匹配主机发起的流量，
  并会替换旧版本遗留的规则。
- **修复** 在内核使用 16K 或 64K 页面大小的 arm64 节点（例如 Raspberry Pi 5）上，
  ztunnel 因 `<jemalloc>: Unsupported system page size` 无法启动的问题。
  arm64 ztunnel 现在针对 64K 页面构建，因此可在 4K、16K 和 64K 页面内核上运行。
  （[Issue #2231](https://github.com/istio/ztunnel/issues/2231)）
- **修复** 当 `PILOT_ENABLE_EDS_DEBOUNCE` 或 `PILOT_ENABLE_WDS_DEBOUNCE`
  设置为 `false` 时，端点或地址发生大量变更可能导致 istiod 停止向代理推送配置的问题。
  原先每次更新都会启动独立推送，持续变更会使推送在队列中堆积并阻塞常规推送。
  现在，推送期间到达的更新会合并到下一次推送。
  新的 `pilot_debounce_bypass_events` 指标会报告每次此类推送承载的更新数量。
- **修复** 镜像标签中 digest 之后附加变体而产生无效引用的问题。
  （[Issue #63078](https://github.com/istio/istio/issues/63078)）
- **修复** 删除 `Service` 后 istiod 保留空端点索引条目的问题。
- **修复** 未解析 `sectionName` 的 `BackendTLSPolicy` 仅为目标 `Service`
  而不是路由到它的 `Gateway` 报告 `Accepted=False` 的问题。
  现在这些 `Gateway` 资源会获得相同的状态条件。
- **修复** 启用 DNS 代理（`ISTIO_META_ENABLE_DNS_SERVER`）的网关获取空 DNS 名称表的问题。
  名称表由代理的出口监听器构建，而默认网关范围没有出口监听器，原先会遗漏所有服务。
  现在网关会获得其可见的每个 `Service`，与默认范围的 Sidecar 一致。
- **修复** `Gateway` 变更或 istiod 启动后 istiod 可能保留过期 Gateway API `Gateway` 列表的问题。
  连接到该 istiod 的 `Gateway` 可能无法获得监听器，
  其 TLS Secret 也会被判定为跨命名空间引用缺少 ReferenceGrant，直至 `Gateway` 再次变更或 istiod 重启。
  （[Issue #63181](https://github.com/istio/istio/issues/63181)）
- **修复** 修订版本标签移动到其他 istiod 修订版本后，`Gateway` 和 `ListenerSet`
  状态未更新的问题。（[Issue #62969](https://github.com/istio/istio/issues/62969)）
- **修复** HBONE 建立期间连接过早就绪，导致配置的 `connect-failure` 重试无法处理
  Ambient 工作负载滚动更新期间连接拒绝的问题。
  在 `proxyMetadata` 中设置 `ISTIO_META_ENABLE_HBONE_CONNECT_WAIT: "true"`，
  可将应用连接就绪状态延迟到收到 CONNECT 接受响应。
  此修复支持 Sidecar、waypoint 和入口网关上的单 HBONE，
  以及 waypoint 和入口网关原生发起的双 HBONE。
  CONNECT 4xx 响应会原样返回而不重试，但 CONNECT 401 会返回 403，
  同时在诊断信息中保留 401。
  此设置要求代理包含 `envoy.transport_sockets.istio_hbone` 和
  `envoy.upstreams.istio_hbone` 扩展。
  istiod 会忽略未报告这两个扩展的代理上的该设置并记录警告。
  （[Issue #58514](https://github.com/istio/istio/issues/58514)）
- **修复** 附加到其他命名空间 `Service` 的网格 `TCPRoute` 或 `TLSRoute`
  被应用到所有命名空间 Sidecar，导致不相关客户端访问该 `Service` 时流量被丢弃的问题。
  现在消费者路由仅应用于路由自身命名空间中的 Sidecar，与 `HTTPRoute` 的行为一致。
  （[Issue #63251](https://github.com/istio/istio/issues/63251)）
- **修复** `PILOT_ENABLE_REMOTE_CREDENTIALS_CONTROLLER=false` 时，
  添加、更新或删除远程集群会导致 istiod 崩溃（空指针解引用）的问题。
- **修复** ztunnel 对包含 HTTP 属性的 `DENY` `AuthorizationPolicy` 的执行。
  ztunnel 无法评估 HTTP 属性，因此现在仅基于其 L4 属性执行这些规则，
  这比请求的限制更严格。此前，其中部分规则未被应用，策略状态消息现已更新以说明此行为。
  （[Issue #61126](https://github.com/istio/istio/issues/61126)）
