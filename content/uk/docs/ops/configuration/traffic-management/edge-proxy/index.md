---
title: Налаштування периферійного проксі
description: Налаштуйте рекомендовані стандартні параметри периферійного проксі Envoy для шлюзів вхідного трафіку.
weight: 65
keywords: [traffic-management,ingress,gateway,edge,security,hardening]
owner: istio/wg-networking-maintainers
test: n/a
---

Коли шлюз Istio розгорнуто як периферійний проксі, безпосередньо відкритий для трафіку від ненадійних клієнтів, Envoy [рекомендує певні налаштування](https://www.envoyproxy.io/docs/envoy/latest/configuration/best_practices/edge) для обмежень буфера, тайм-аутів, параметрів HTTP/2, очищення заголовків та обмежень зʼєднань.

API Istio `ProxyConfig.ConnectionSettings` дає змогу застосувати ці рекомендації за один крок за допомогою профілю `EDGE` або налаштувати окремі параметри для будь-якого проксі.

Повний опис полів див. у довіднику [`ProxyConfig.ConnectionSettings`](/docs/reference/config/istio.mesh.v1alpha1/#ProxyConfig-ConnectionSettings).

## Застосування профілю `EDGE` {#applying-the-edge-profile}

Встановіть `profile: EDGE` у `connectionSettings`, щоб застосувати до шлюзу рекомендовані Envoy стандартні параметри периферійного проксі. Профіль можна встановити глобально через `MeshConfig` або для окремого шлюзу за допомогою анотації podʼа.

### Глобальна конфігурація {#global-configuration}

{{< text syntax=yaml snip_id=none >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    defaultConfig:
      connectionSettings:
        profile: EDGE
{{< /text >}}

### Анотація для окремого шлюзу {#per-gateway-annotation}

{{< text syntax=yaml snip_id=none >}}
metadata:
  annotations:
    "proxy.istio.io/config": '{"connectionSettings": {"profile": "EDGE"}}'
{{< /text >}}

### Стандартні значення профілю `EDGE` {#edge-profile-defaults}

Профіль `EDGE` застосовує наведені нижче стандартні значення. Явно встановлене значення будь-якого поля завжди має пріоритет над стандартним значенням профілю.

| Параметр | Стандартне значення |
|----------|---------------------|
| `listenerPerConnectionBufferLimitBytes` | `32768 (32 KiB)` |
| `clusterPerConnectionBufferLimitBytes` | `32768 (32 KiB)` |
| `httpIdleTimeout` | `3600s` (1 година) |
| `httpRequestTimeout` | `300s` (5 хвилин) |
| `httpStreamIdleTimeout` | `300s` (5 хвилин) |
| `httpMaxConcurrentStreams` | 100 |
| `http2InitialStreamWindowSize` | `65536 (64 KiB)` |
| `http2InitialConnectionWindowSize` | 1048576 (1 MiB) |
| `httpRequestHeadersTimeout` | `60s` (1 хвилина) |
| `httpHeadersWithUnderscoresAction` | `REJECT_REQUEST` |
| `httpMergeSlashes` | true |
| `httpPathWithEscapedSlashesAction` | `UNESCAPE_AND_REDIRECT` |

{{< tip >}}
Стандартні значення профілю `EDGE` застосовуються лише до проксі шлюзів (Router), навіть якщо параметр встановлено глобально через `MeshConfig`. Однак явно встановлені поля `connectionSettings` (без використання стандартних значень профілю) застосовуються до всіх типів проксі, включно з sidecar.
{{< /tip >}}

## Перевизначення стандартних значень профілю {#overriding-profile-defaults}

Ви можете встановити `profile: EDGE` і перевизначити окремі параметри. Наприклад, щоб збільшити максимальну кількість одночасних потоків:

{{< text syntax=yaml snip_id=none >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    defaultConfig:
      connectionSettings:
        profile: EDGE
        httpMaxConcurrentStreams: 200
{{< /text >}}

Або за допомогою анотації podʼа:

{{< text syntax=yaml snip_id=none >}}
metadata:
  annotations:
    "proxy.istio.io/config": '{"connectionSettings": {"profile": "EDGE", "httpMaxConcurrentStreams": 200}}'
{{< /text >}}

## Налаштування окремих параметрів без профілю {#configuring-individual-settings-without-a-profile}

Ви можете встановити окремі поля `connectionSettings` без використання профілю. Це корисно, коли потрібно налаштувати певні параметри зʼєднань без застосування повного набору стандартних значень для периферійного проксі.

{{< text syntax=yaml snip_id=none >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    defaultConfig:
      connectionSettings:
        httpIdleTimeout: 600s
        httpMaxConcurrentStreams: 50
{{< /text >}}

Якщо профіль не встановлено, додаткові стандартні значення не застосовуються. Діють лише явно встановлені поля.

## Глобальне обмеження низхідних зʼєднань {#global-downstream-connection-limit}

Поле `globalDownstreamConnectionLimit` визначає максимальну кількість низхідних (downstream) зʼєднань, які прийматиме проксі. Для цього використовується менеджер перевантаження Envoy у початковій конфігурації.

{{< text syntax=yaml snip_id=none >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    defaultConfig:
      connectionSettings:
        profile: EDGE
        globalDownstreamConnectionLimit: 10000
{{< /text >}}

Це поле має пріоритет над значенням метаданих проксі `ISTIO_META_GLOBAL_DOWNSTREAM_MAX_CONNECTIONS`, яке, своєю чергою, має пріоритет над застарілим прапорцем середовища виконання `overload.global_downstream_max_connections`.

## Звʼязок з іншими API {#relationship-with-other-apis}

**DestinationRule**: `ConnectionSettings` налаштовує низхідну сторону проксі (слухачів і HTTP Connection Manager), тоді як `connectionPoolSettings` ресурсу DestinationRule налаштовує висхідну сторону кластера. Обидва параметри застосовуються незалежно на різних етапах проходження трафіку та не перевизначають один одного.

**Нормалізація шляху**: якщо поля `httpMergeSlashes` та `httpPathWithEscapedSlashesAction` у `ConnectionSettings` встановлено, вони мають пріоритет над відповідними параметрами `pathNormalization` у `MeshConfig`. Рекомендації щодо вибору параметрів нормалізації шляху див. у [рекомендаціях з безпеки](/docs/ops/best-practices/security/#understand-path-normalization-in-authorization-policy).
