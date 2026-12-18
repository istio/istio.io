---
title: ISTIO-SECURITY-2026-011
subtitle: 安全公告
description: 针对 istiod 拒绝服务、Ambient 工作负载身份冒充、Ambient 策略执行以及多集群 Secret 访问的 Istio 安全修复。
cves: []
cvss: "8.6"
vector: "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:N/I:N/A:H"
releases: ["1.32.0 to 1.32.1", "1.31.0 to 1.31.5", "1.30.0 to 1.30.9"]
publishdate: 2026-12-17
keywords: [CVE]
skip_seealso: true
---

{{< security_bulletin >}}

## CVE

### Istio CVE {#istio-cves}

- __[GHSA-9437-hqf7-89h4](https://github.com/istio/istio/security/advisories/GHSA-9437-hqf7-89h4)__ (CVSS score 8.6, High)：
  即使客户端断开连接，istiod 仍会在内存中保留 xDS 客户端报告的每个 `ISTIO_VERSION` 值。
  客户端可以在重复连接中发送非常大且唯一的值，直至 istiod 内存耗尽。
  此请求在端口 15010 上不需要凭据，在端口 15012 上也不需要有效的工作负载身份；
  重复发送会使控制平面持续不可用，影响整个网格的配置分发、证书签发以及注入和验证 Webhook。
  此漏洞由 [Micah Nagel](https://github.com/mjnagel) 报告。
- __[GHSA-232f-jhpg-rvj4](https://github.com/istio/istio/security/advisories/GHSA-232f-jhpg-rvj4)__ (CVSS score 8.2, High)：
  ztunnel 接受了未编码为上下文特定原始值的 `SubjectAltName` 条目。
  当 Istio 使用会将 CSR 主题备用名称复制到所签发证书中的外部签名器时，
  工作负载可能获得一份同时包含真实身份和编码错误 SAN 中隐藏的第二个身份的证书，
  ztunnel 会将对等端验证为该第二个身份。
  这是 GHSA-jjv7-h974-mjch 的 ztunnel 对应问题，后者修复了 istiod 中相同的解析缺陷。
  此漏洞由 OpenAI Security Research 的 Dave Aitel 报告。
- __[GHSA-6v6w-3mxm-pq9g](https://github.com/istio/istio/security/advisories/GHSA-6v6w-3mxm-pq9g)__ (CVSS score 6.8, Moderate)：
  在 Ambient 模式下，使用空 `selector: {}` 编写的 `PeerAuthentication` 或
  `AuthorizationPolicy` 会被静默忽略。以此方式编写的网格级或命名空间级策略会失效，
  因而不会要求 `STRICT` mTLS 或应用鉴权规则，这些策略本应阻止的流量也会被接受。
  此漏洞由 [Hüseyin Tunay Çelik](https://github.com/Tunaycel) 报告。
- __[GHSA-5fmr-m6jq-h632](https://github.com/istio/istio/security/advisories/GHSA-5fmr-m6jq-h632)__ (CVSS score 6.3, Moderate)：
  在多集群安装中，通过证书、XFCC 或 OIDC 验证的代理可以声明属于另一个集群的 `CLUSTER_ID`，
  并通过 SDS 接收该集群的 `kubernetes://` Secret，
  从而绕过 GHSA-gf6w-6mxv-5fj4 的修复。

### 其他 Istio 安全修复 {#other-istio-security-fixes}

- [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7) /
  CVE-2026-145367 的修复仍存在缺口，该漏洞发布于
  [ISTIO-SECURITY-2026-010](/zh/news/security/istio-security-2026-010)。
  在之前的补丁版本中，ztunnel 仍会静默忽略使用 `source.trustDomain`
  条件的 `DENY` `AuthorizationPolicy`。本版本完善了该修复。
- istiod 会获取解析到回环地址的 `RequestAuthentication` `jwksUri` 目标。
  istiod 在服务端获取 JWKS，因此回环 `jwksUri` 可能访问 istiod Pod 上信任 localhost
  调用者的端点，例如 istiod 自身的调试端点。现在默认阻止回环地址。
  此问题由 Kai Martin（`kg3n`）报告。
- 获取的 WASM 模块中 tar 条目声明的大小未经限制便被用作分配大小，
  可能使模块服务器崩溃或耗尽 `istio-agent` 的内存。
- 在 Ambient 模式下，如果工作负载的 `PeerAuthentication` 未设置顶层模式、
  且某个端口使用 `PERMISSIVE` 或 `DISABLE`，同时命名空间 `PeerAuthentication`
  也未设置模式，则该工作负载在网格级 `STRICT` 策略下可能失去所有端口的 `STRICT` mTLS。

## 我受到影响了吗？{#am-i-impacted}

- **拒绝服务**：所有安装都可能受到 `GHSA-9437-hqf7-89h4` 的影响。
- **工作负载身份**：如果您在 Ambient 模式下使用会将 CSR 主题备用名称复制到所签发证书中的外部签名器，
  例如搭配 cert-manager CA Issuer 的 `istio-csr`，则可能受到 `GHSA-232f-jhpg-rvj4` 的影响。
- **Ambient 模式策略**：如果任何由 ztunnel 执行的 `PeerAuthentication` 或
  `AuthorizationPolicy` 使用了空 `selector: {}`，则可能受到 `GHSA-6v6w-3mxm-pq9g` 的影响。
  修复后这些策略会生效，因此请在升级前进行检查。
- **多集群 Secret**：如果您运行多集群网格，且其他集群可以访问 istiod
  （例如通过东西向网关访问），则可能受到 `GHSA-5fmr-m6jq-h632` 的影响。

## 缓解措施 {#mitigation}

- Istio 1.32 用户：升级至 **1.32.2** 或更高版本。
- Istio 1.31 用户：升级至 **1.31.6** 或更高版本。
- Istio 1.30 用户：升级至 **1.30.10** 或更高版本。
- 有关漏洞及其缓解措施的更多详细信息，请查阅上面列出的每个 GHSA 的公告信息。
