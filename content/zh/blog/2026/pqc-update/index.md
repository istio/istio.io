---
title: "Istio 后量子密码学更新"
description: 讨论 NSA 最近发布的后量子密码学公告及其对 Istio 的影响。
publishdate: 2026-12-09
attribution: "Jackie Maertens、Mitch Connors 和 Francisco Herrera，代表 Istio PSWG、指导委员会和技术监督委员会；Translated by Wilson Wu (DaoCloud)"
keywords: [istio, post-quantum cryptography]
---

Istio 产品安全工作组（PSWG）、指导委员会和技术监督委员会谨此确认并讨论
NSA 最近发布的[公告](https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF)，
该公告建议立即采用后量子密码学。

## 摘要 {#summary}

Istio 1.32 及更高版本在所有 TLS 连接上默认支持 NSA 推荐的混合曲线。
对于早期版本（1.26 及更高版本），可以通过设置 `meshConfig.tlsDefaults.ecdhCurves`
将其添加到入口和出口网关。网格 mTLS 没有曲线设置，因此要从网格流量中移除独立的传统曲线，
需要使用 [PQC 合规策略](/zh/docs/reference/commands/pilot-discovery/#compliance-policy)，
这可能会影响非 Istio 客户端的连接。

## 对 Istio 有何影响？ {#how-does-this-impact-istio}

Istio 依赖密码学来保护流量机密性，
并确保连接和请求来自合法参与方。
根据该公告，应将 `P-256`、`X25519` 和 `Ed25519` 等 256 位椭圆曲线算法视为已弱化。
`RSA 3072` 和 `P-384` 可作为过渡措施，
最终目标是采用后量子算法 `ML-KEM` 和 `ML-DSA`。
这并不表示 Istio 当前使用的密码学已遭利用，
但现在被记录的流量未来可能会被解密。

与 Istio 密码学相关的工作流程可分为密钥交换、签名和证书几类：

- **服务到服务、网关和控制平面的 TLS 连接：**攻击者可以记录受量子易受攻击密钥交换保护的流量，
  并在以后解密，从而暴露敏感请求、响应和凭据。
- **基于证书的身份验证：**攻击者可以破解与证书相关的签名密钥，
  并冒充工作负载、网关或控制平面端点。
  CA 签名密钥泄露还可能导致证书伪造。
- **工作负载通过身份验证获取证书：**伪造的 Kubernetes 服务账户令牌可能破坏与
  Istiod CA 的身份验证，并导致未经授权地签发工作负载证书。
- **基于 JWT 的请求身份验证：**伪造的令牌可以冒充用户或服务，
  并可能在授权策略信任其身份或声明的场景中获得访问权限。
  这会影响使用 JWT 请求身份验证的部署。

要增强 Istio 密码学工作流程，用户必须使用后量子密码学保护流量和身份。

## Istio 用户应采取哪些步骤通过 PQC 保护网格？ {#what-steps-should-istio-users-take-to-secure-their-mesh-with-pqc}

我们建议通过三个步骤保护网格：首先为 TLS 能力添加 PQC，
然后从支持范围中移除部分传统曲线，最后将签名和证书迁移到 PQC。

### 1. 添加对已批准 TLS 密钥交换的支持（立即执行） {#1-add-support-for-approved-tls-key-exchange-immediate}

升级到 Istio 1.32 或更高版本，即可为所有 Istio 组件添加已批准的 X25519MLKEM768
混合 TLS 密钥交换支持。早期版本可通过将该算法添加到
`tlsDefaults.ecdhCurves` [列表](/zh/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-TLSConfig-ecdh_curves)
中，为出口和入口网关添加 X25519MLKEM768 支持。

### 2. 移除对已弱化 TLS 密钥交换的支持（2027 年 1 月前） {#2-remove-support-for-weakened-tls-key-exchange-by-jan-2027}

为了移除对 P-256 和 X25519 TLS 密钥交换的支持，我们建议将
`tlsDefaults.ecdhCurves`
（[配置文档](/zh/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-TLSConfig-ecdh_curves)）
设置为 `[X25519MLKEM768, P-384]`。
请注意，移除 P-256 和 X25519 支持可能会中断旧系统与 Istio 入口和出口网关之间的连接。
网格 mTLS（Sidecar、waypoint 和 ztunnel）没有曲线设置。
此时，移除传统曲线的唯一方式是在 istiod、Sidecar 和 ztunnel 上设置
[PQC 合规策略](/zh/docs/reference/commands/pilot-discovery/#compliance-policy)。
在 istiod 上，该策略适用于其配置的每个代理（包括入口和出口网关），
因此会覆盖上述 `ecdhCurves` 设置，网关将仅接受 X25519MLKEM768。

### 3. 将签名和证书迁移到已批准的曲线（2027 年 3 月前） {#3-migrate-signatures-and-certificates-to-approved-curves-by-march-2027}

安全的 Istio 安装应始终使用用户提供的 CA 或插件，
而不是 Istio 默认安装的、仅用于演示的自签名 CA。
如果尚未这样做，请将信任根轮换为 P-384 证书。
然后，使用 `meshConfig` 更新 Envoy 的证书生成曲线：

{{< text yaml >}}
meshConfig:
  defaultConfig:
    proxyMetadata:
      ECC_SIGNATURE_ALGORITHM: "ECDSA"
      ECC_CURVE: "P384"
{{< /text >}}

请关注 istio/ztunnel 后续版本中的 P-384 证书支持。

## 哪些 Istio 组件和依赖项使用受影响的曲线？ {#which-istio-components-and-dependencies-use-the-affected-curves}

### TLS 密钥交换 {#tls-key-exchange}

- **控制平面（Istiod）：**Istiod 在其 TLS 服务器上接受 Go 默认的密钥交换组
  （[xDS]({{< github_blob >}}/pilot/pkg/bootstrap/server.go#L821-L839)、
  [webhook]({{< github_blob >}}/pilot/pkg/bootstrap/webhook.go#L55-L64)）。
  从 Go 1.24 起，这些默认值除了包含供不支持该功能的客户端使用的传统曲线外，
  还[包含混合后量子密钥交换 `X25519MLKEM768`](https://pkg.go.dev/crypto/tls#Config)。
  因此，该混合算法开箱即用，但并非强制要求。请注意，`fips-140-2` 和 `fips-140-3`
  [合规策略]({{< github_blob >}}/pkg/model/fips.go#L53-L80)会将
  Istiod 限制为仅使用传统曲线。
- **网关和到外部服务的 TLS 发起连接：**将 `meshConfig.tlsDefaults.ecdhCurves`
  或 Gateway 服务器上的 `tls.ecdhCurves` 设置为首先使用 `X25519MLKEM768`，
  然后使用 `P-384` 等传统曲线，以支持尚不兼容的客户端。
  对于 Kubernetes Gateway API 资源，请使用网格范围的 `meshConfig.tlsDefaults.ecdhCurves` 设置；
  目前尚不支持按 Gateway 单独配置。
- **网格 mTLS（Sidecar 和 Ambient）：**目前无法为网格 mTLS 设置曲线。
  唯一选项是在 Istiod、Sidecar 和 ztunnel 上设置实验性环境变量
  [`COMPLIANCE_POLICY=pqc`](/zh/docs/reference/commands/pilot-discovery/#compliance-policy)。
  该选项会强制仅使用 TLS 1.3 和 `X25519MLKEM768` 密钥交换且不提供回退，
  因此任何不支持该算法的对等端都将无法连接。
  它不会更改证书密钥类型。启用前请仔细测试。
- 独立于密钥交换设置，请尽可能使用 `STRICT` 模式的 `PeerAuthentication`，
  以免网格流量以明文传输。

### 证书 {#certificates}

- **根 CA：**使用密钥为 `P-384` 或 `RSA 3072+` 的插件 CA（`cacerts`）。
  对于内置的自签名 CA，`CITADEL_SELF_SIGNED_CA_RSA_KEY_SIZE=3072`
  仅适用于新创建的根证书。更改运行中网格的根证书属于根证书轮换，
  必须进行规划以避免停机。
- **工作负载证书（Sidecar）：**默认为 `RSA 2048`。请在代理元数据中设置
  `ECC_SIGNATURE_ALGORITHM=ECDSA` 和 `ECC_CURVE=P384`。
- **工作负载证书（Ambient）：**ztunnel 目前使用 `P-256`。`P-384` 选项（`ECC_CURVE=P384`）已经合并，
  将在后续版本中提供。
- Istio 证书目前不支持后量子签名（`ML-DSA`）。

### Istio 之外 {#outside-istio}

- **服务账户令牌：**咨询 Kubernetes 提供商，确认集群中使用哪个密钥为服务账户令牌签名。
- **JWT 请求身份验证：**确认您的身份提供商使用哪些签名算法和密钥大小。

## Istio 项目正在采取哪些行动？ {#what-actions-are-being-taken-by-the-istio-project}

Istio 项目正在与维护者、贡献者和更广泛的生态系统社区合作，
以加强密码学保护并让用户更好地控制安全配置：

- 我们正在评估将混合后量子密钥交换作为网格 mTLS 和网关的首选默认值，
  并保留传统回退以兼容现有对等端。
- 我们正在为 Ambient 工作负载证书添加 `P-384` 选项
  （[`istio/ztunnel#2297`](https://github.com/istio/ztunnel/pull/2297)，已合并），
  并为内置自签名 CA 添加相同选项
  （[`istio/istio#63165`](https://github.com/istio/istio/pull/63165)，
  已合并，将在 1.31.6 和 1.32.2 中提供）。
- 我们正在研究简化配置，使迁移到更强的设置不必使用许多独立标志。
- 我们正在跟进 Go 中的相关工作：CNSA 2.0 配置
  （[`golang/go#79406`](https://github.com/golang/go/issues/79406)）和密钥交换增强
  （[`golang/go#83640`](https://github.com/golang/go/issues/83640)、
  [`golang/go#83641`](https://github.com/golang/go/issues/83641)）。

请关注 Istio GitHub 仓库和发行说明以获取更新。
