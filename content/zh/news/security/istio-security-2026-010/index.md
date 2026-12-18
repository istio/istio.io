---
title: ISTIO-SECURITY-2026-010
subtitle: 安全公告
description: 针对 istiod 拒绝服务、工作负载身份冒充、Ambient 模式授权绕过和内部注解问题的 Istio 安全修复。
cves: [CVE-2026-145368, CVE-2026-145366, CVE-2026-145372, CVE-2026-145370, CVE-2026-145371, CVE-2026-145367, CVE-2026-145369]
cvss: "8.6"
vector: "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:N/I:N/A:H"
releases: ["1.32.0", "1.31.0 to 1.31.4", "1.30.0 to 1.30.8"]
publishdate: 2026-12-02
keywords: [CVE]
skip_seealso: true
---

{{< security_bulletin >}}

## CVE

### Istio CVE {#istio-cves}

- __[CVE-2026-145368](https://nvd.nist.gov/vuln/detail/CVE-2026-145368) / [GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (CVSS score 8.6, High)：
  xDS NACK 针对数据流从未订阅的类型时，会导致 istiod 解引用空的 watched resource 并退出。
  此请求在端口 15010 上不需要凭据，在端口 15012 上也不需要有效的工作负载身份；
  重复发送该请求会使控制平面持续不可用，影响整个网格的配置分发、证书签发以及注入和验证 Webhook。
  此漏洞由 [@ryu11235](https://github.com/ryu11235) 报告。
- __[CVE-2026-145366](https://nvd.nist.gov/vuln/detail/CVE-2026-145366) / [GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (CVSS score 8.2, High)：
  当 Istio 使用会将 CSR 主题备用名称复制到所签发证书中的外部签名器时，
  工作负载可能获得一份同时包含其真实身份和编码错误 SAN 中隐藏的第二个身份的证书。
  istiod 会将该工作负载验证为另一个服务账户；根据该账户的 RBAC 权限，
  这可能通过 SDS 泄露其他命名空间的 TLS 私钥，并在文档所示的 `istio-csr` 布局中泄露网格 CA 签名密钥。
  此漏洞由 OpenAI Security Research 的 Dave Aitel 报告。
- __[CVE-2026-145372](https://nvd.nist.gov/vuln/detail/CVE-2026-145372) / [GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (CVSS score 7.7, High)：
  禁用 Kubernetes Gateway API 支持（`PILOT_ENABLE_GATEWAY_API=false`）时，
  具有命名空间级权限的用户可以通过向网格工作负载 Pod 添加
  `gateway.networking.k8s.io/gateway-name` 标签，或创建其 TLS `credentialName` 引用其他命名空间
  `Secret` 的 Istio `Gateway`，使 istiod 持续崩溃重启。
  此漏洞由 [Marco Cadetg](https://github.com/domcyrus) 报告。
- __[CVE-2026-145370](https://nvd.nist.gov/vuln/detail/CVE-2026-145370) / [GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (CVSS score 7.7, High)：
  istiod 读取 JWKS 和 OpenID discovery 响应时没有大小限制。
  能够创建或更新 `RequestAuthentication` 的用户可以将 `jwksUri` 或 issuer 指向返回任意大响应的端点，
  使 istiod 因 OOM 被终止，并中断整个网格的配置分发。
  此漏洞由 [@Reload3d](https://github.com/Reload3d) 报告。
- __[CVE-2026-145371](https://nvd.nist.gov/vuln/detail/CVE-2026-145371) / [GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (CVSS score 7.7, High)：
  在已加入 waypoint 的命名空间中，能够创建 `ServiceEntry` 的用户可以使用没有端点的
  `DNS` 或 `DNS_ROUND_ROBIN` `ServiceEntry` 使 istiod 崩溃，从而导致整个网格的控制平面拒绝服务。
  此漏洞由 [@Kuromesi](https://github.com/Kuromesi) 报告。
- __[CVE-2026-145367](https://nvd.nist.gov/vuln/detail/CVE-2026-145367) / [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (CVSS score 6.8, Moderate)：
  在 Ambient 模式下，ztunnel 未强制执行 `AuthorizationPolicy` 的 `trustDomains`、`notTrustDomains`
  字段或 `source.trustDomain` 条件，也未在 `principals`、`notPrincipals` 和
  `source.principal` 条件中展开信任域别名。因此，`DENY` 策略可能失效，
  `ALLOW` 策略则可能放行本应排除的身份。Sidecar 和 waypoint 代理不受影响。
  此漏洞由 [Kadirhan Emre Memis](https://github.com/kassvl) 报告。
- __[CVE-2026-145369](https://nvd.nist.gov/vuln/detail/CVE-2026-145369) / [GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (CVSS score 6.4, Moderate)：
  Istio 资源可能携带预留供内部使用的
  `internal.istio.io/gateway-semantics` 和 `internal.istio.io/service-account-name` 注解，
  这些注解可用于改变验证行为或提升权限。
  现在，验证会拒绝这些注解，istiod 从集群读取资源时也会忽略它们。
  此漏洞由 [Maoyi Xie](https://github.com/maoyixie) 报告。

### 其他 Istio 安全修复 {#other-istio-security-fixes}

- Istio CA 的可信节点冒充路径（`CA_TRUSTED_NODE_ACCOUNTS`）原先接受任何 SPIFFE 信任域中的冒充身份。
  现在只接受网格配置的信任域。
  此问题由 eric-owo 报告。

## 我受到影响了吗？{#am-i-impacted}

- **拒绝服务**：所有安装都可能受到 `GHSA-r567-vfff-9c27` 的影响。
  设置了 `PILOT_ENABLE_GATEWAY_API=false` 时可能受到 `GHSA-vwc3-94w5-r373` 的影响；
  如果不受信任的用户可以创建或更新 `RequestAuthentication` 资源，
  则可能受到 `GHSA-7vw6-2xxx-fch6` 的影响；如果您使用 waypoint，
  且不受信任的用户可以创建 `ServiceEntry` 资源，则可能受到 `GHSA-g435-phf9-7g5m` 的影响。
- **工作负载身份**：如果您使用的外部签名器会将 CSR 主题备用名称复制到签发的证书中
  （例如搭配 cert-manager CA Issuer 的 `istio-csr`），则可能受到 `GHSA-jjv7-h974-mjch` 的影响。
- **Ambient 模式授权**：如果 ztunnel 执行的 `AuthorizationPolicy` 使用信任域字段或条件、
  或使用依赖信任域别名的 principal，则可能受到 `GHSA-2crx-44xc-8wq7` 的影响。
  此修复会改变这些策略匹配流量的方式，因此请在升级前进行检查。
  请参阅 [1.32.1 发布公告](/zh/news/releases/1.32.x/announcing-1.32.1)。
- **内部注解**：如果不受信任的用户可以创建 Istio 资源，则可能受到 `GHSA-94hp-7c48-x2x3` 的影响。

## 缓解措施 {#mitigation}

- Istio 1.32 用户：升级至 **1.32.1** 或更高版本。
- Istio 1.31 用户：升级至 **1.31.5** 或更高版本。
- Istio 1.30 用户：升级至 **1.30.9** 或更高版本。
- 有关漏洞及其缓解措施的更多详细信息，请查阅上面列出的每个 GHSA 的公告信息。
