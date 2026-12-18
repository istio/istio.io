---
title: Статистика Envoy
description: Тонке управління статистикою Envoy.
weight: 10
aliases:
  - /uk/help/ops/telemetry/envoy-stats
  - /uk/docs/ops/telemetry/envoy-stats
owner: istio/wg-policies-and-telemetry-maintainers
test: yes
---

Proxy Envoy зберігає детальну статистику про мережевий трафік.

Статистика Envoy охоплює лише трафік для конкретного екземпляра Envoy. Див. [Спостережуваність](/docs/tasks/observability/) для постійної телеметрії Istio на рівні сервісу. Статистика, яку записують проксі Envoy, може надати більше інформації про конкретні екземпляри podʼів.

Щоб переглянути статистику для podʼа:

{{< text syntax=bash snip_id=get_stats >}}
$ kubectl exec "$POD" -c istio-proxy -- pilot-agent request GET stats
{{< /text >}}

Envoy генерує статистику про свою поведінку, визначаючи статистику за функцією проксі. Приклади включають:

- [Upstream connection](https://www.envoyproxy.io/docs/envoy/latest/configuration/upstream/cluster_manager/cluster_stats)
- [Listener](https://www.envoyproxy.io/docs/envoy/latest/configuration/listeners/stats)
- [HTTP Connection Manager](https://www.envoyproxy.io/docs/envoy/latest/configuration/http/http_conn_man/stats)
- [TCP proxy](https://www.envoyproxy.io/docs/envoy/latest/configuration/listeners/network_filters/tcp_proxy_filter#statistics)
- [Router](https://www.envoyproxy.io/docs/envoy/latest/configuration/http/http_filters/router_filter.html?highlight=vhost#statistics)

Стандартно, Istio конфігурує Envoy для запису мінімального набору статистики, щоб зменшити загальне навантаження на ЦП і памʼять встановлених проксі. Стандартні ключі для збору:

- `cluster_manager`
- `listener_manager`
- `server`
- `cluster.xds-grpc`

Щоб переглянути налаштування Envoy для збору статистичних даних, використовуйте [`istioctl proxy-config bootstrap`](/docs/reference/commands/istioctl/#istioctl-proxy-config-bootstrap) і дотримуйтесь [детального огляду конфігурації Envoy](/docs/ops/diagnostic-tools/proxy-cmd/#deep-dive-into-envoy-configuration). Envoy збирає статистичні дані лише за елементами, що відповідають `inclusion_list` в JSON-елементі `stats_matcher`.

{{< tip >}}
Зверніть увагу: Імена статистики Envoy можуть змінюватися залежно від складу конфігурації Envoy. Як результат, імена статистики для Envoy, які керуються Istio, залежать від поведінки конфігурації Istio. Якщо ви будуєте або підтримуєте панелі управління або оповіщення на основі статистики Envoy, **рекомендується** перевірити статистику в canary-середовищі **перед оновленням Istio**. Див. розділ [Як Istio формує назви ресурсів Envoy](#istio-naming-of-envoy-resources), щоб дізнатися, як утворюються ці назви.
{{< /tip >}}

Щоб налаштувати проксі Istio для запису додаткової статистики, ви можете додати [`ProxyConfig.ProxyStatsMatcher`](/docs/reference/config/istio.mesh.v1alpha1/#ProxyStatsMatcher) до конфігурації вашої mesh. Наприклад, щоб увімкнути статистику для запобіжників, повторних запитів, upstream-зʼєднань і тайм-аутів запитів глобально, ви можете вказати matcher статистики наступним чином:

{{< tip >}}
Проксі потрібно перезапустити, щоб застосувати конфігурацію matcher статистики.
{{< /tip >}}

{{< text syntax=yaml snip_id=proxyStatsMatcher >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    defaultConfig:
      proxyStatsMatcher:
        inclusionRegexps:
          - ".*outlier_detection.*"
          - ".*upstream_rq_retry.*"
          - ".*upstream_cx_.*"
        inclusionSuffixes:
          - "upstream_rq_timeout"
{{< /text >}}

Ви також можете перевизначити глобальну конфігурацію збігу статистики для кожного проксі, використовуючи анотацію `proxy.istio.io/config`. Наприклад, щоб налаштувати таку ж генерацію статистики, як вище, ви можете додати анотацію до проксі шлюзу або робочого навантаження наступним чином:

{{< text syntax=yaml snip_id=proxyIstioConfig >}}
metadata:
  annotations:
    proxy.istio.io/config: |-
      proxyStatsMatcher:
        inclusionRegexps:
        - ".*outlier_detection.*"
        - ".*upstream_rq_retry.*"
        - ".*upstream_cx_.*"
        inclusionSuffixes:
        - "upstream_rq_timeout"
{{< /text >}}

{{< tip >}}
Зверніть увагу: Якщо ви використовуєте `sidecar.istio.io/statsInclusionPrefixes`, `sidecar.istio.io/statsInclusionRegexps` і `sidecar.istio.io/statsInclusionSuffixes`, розгляньте можливість переходу до конфігурації на основі `ProxyConfig`, оскільки вона забезпечує глобальні стандартні налаштування і єдину можливість перевизначити конфігурацію на шлюзі та sidecar проксі.
{{< /tip >}}

## Як Istio формує назви ресурсів Envoy {#istio-naming-of-envoy-resources}

Envoy групує більшість статистичних даних за кластером, менеджером зʼєднань або адресою listener-а, до яких вони належать. Istio формує назви кластерів і менеджерів зʼєднань, перетворюючи конфігурацію mesh на конфігурацію Envoy. Тому ці назви також зʼявляються в назвах статистики, мітках Prometheus і логах доступу.

{{< warning >}}
Наведені нижче назви описують поточну поведінку Istio. Це не стабільний API, і назви можуть змінюватися між релізами. Перевіряйте статистику в canary-середовищі перед оновленням. Щоб статистика кластерів не залежала від цих назв, [налаштуйте назви статистики кластерів](#customize-cluster-stat-names).
{{< /warning >}}

Ці назви застосовуються до sidecar-проксі та шлюзів. Waypoint-проксі в ambient-режимі використовують інші назви кластерів, а ztunnel не використовує Envoy.

| Ресурс | Формат назви | Приклад |
|--------|--------------|---------|
| Вихідний кластер | `outbound\|<port>\|<subset>\|<service FQDN>` | `outbound\|9080\|v1\|reviews.default.svc.cluster.local` |
| Вхідний кластер | `inbound\|<target port>\|\|` | `inbound\|9080\|\|` |
| Імʼя TLS-сервера вихідного зʼєднання (SNI) | `outbound_.<port>_.<subset>_.<service FQDN>` | `outbound_.9080_._.reviews.default.svc.cluster.local` |
| Кластери для всіх інших випадків | `PassthroughCluster`, `BlackHoleCluster`, `InboundPassthroughCluster` | `PassthroughCluster` |
| Кластери початкової конфігурації проксі | `xds-grpc`, `sds-grpc`, `prometheus_stats`, `agent` | `xds-grpc` |
| Менеджер HTTP-зʼєднань вихідного трафіку | `outbound_<bind address>_<port>` | `outbound_0.0.0.0_9080` |
| Менеджер HTTP-зʼєднань вхідного трафіку | `inbound_<bind address>_<target port>` | `inbound_0.0.0.0_9080` |
| TCP-проксі | Назва статистики цільового кластера або `<name>.<namespace>` ресурсу `VirtualService` для зважених маршрутів | `outbound\|3306\|\|mysql.default.svc.cluster.local` |

Сегмент підмножини у назві вихідного кластера порожній, якщо не застосовано підмножину [`DestinationRule`](/docs/reference/config/networking/destination-rule/), наприклад `outbound|9080||reviews.default.svc.cluster.local`. Envoy створює статистику трафіку кластера, наприклад `upstream_rq_total`, коли проксі вперше надсилає до нього трафік. Тому статистика відсутня для кластерів, які ще не отримували трафік. Щоб переглянути кластери й listener-и проксі, див. [налагодження Envoy та Istiod](/docs/ops/diagnostic-tools/proxy-cmd/#deep-dive-into-envoy-configuration).

У назвах більшості кластерів і менеджерів HTTP-зʼєднань, які використовуються в статистиці, Istio додає роздільник `;`, наприклад:

{{< text syntax=plain snip_id=none >}}
cluster.outbound|9080||reviews.default.svc.cluster.local;.upstream_rq_total
http.outbound_0.0.0.0_9080;.downstream_rq_total
{{< /text >}}

Конфігурація початкового запуску проксі вилучає ці назви в теги, які стають мітками у виводі Prometheus для Envoy. Наприклад, метрика `envoy_cluster_upstream_rq_total` має мітку `cluster_name` зі значенням `outbound|9080||reviews.default.svc.cluster.local`. Найчастіше використовуються такі теги:

- `cluster_name`: назва кластера.
- `http_conn_manager_prefix`: назва менеджера HTTP-зʼєднань.
- `tcp_prefix`: назва TCP-проксі.
- `response_code` і `response_code_class`: код відповіді HTTP, наприклад `200` або `2xx`.
- `listener_address`: адреса listener-а, наприклад `0.0.0.0_15006`.

Повний перелік тегів і виразів для їх вилучення можна переглянути в елементі `stats_config` у виводі команди [`istioctl proxy-config bootstrap`](/docs/reference/commands/istioctl/#istioctl-proxy-config-bootstrap).

## Налаштування назв статистики кластерів {#customize-cluster-stat-names}

Параметри конфігурації mesh [`inboundClusterStatName`](/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-inbound_cluster_stat_name) і [`outboundClusterStatName`](/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-outbound_cluster_stat_name) замінюють назви кластерів у статистиці шаблоном, який ви задаєте. Назви самих кластерів не змінюються, тому це не впливає на маршрутизацію та вивід `istioctl proxy-config`. У шаблоні можна використовувати такі змінні:

| Змінна | Значення |
|--------|----------|
| `%SERVICE%` | `<name>.<namespace>` для сервісів Kubernetes, повне імʼя хоста в інших випадках |
| `%SERVICE_NAME%` | `<name>` для сервісів Kubernetes, повне імʼя хоста в інших випадках |
| `%SERVICE_FQDN%` | Повне імʼя хоста сервісу, наприклад `reviews.default.svc.cluster.local` |
| `%SERVICE_PORT%` | Порт сервісу |
| `%SERVICE_PORT_NAME%` | Назва порту сервісу |
| `%TARGET_PORT%` | Цільовий порт навантаження. Має значення лише для назв `inboundClusterStatName` |
| `%SUBSET_NAME%` | Назва підмножини `DestinationRule`. Лише для `outboundClusterStatName` |

Istio додає до результату роздільник `;`, щоб тег `cluster_name` продовжував працювати. Ці самі шаблони також задають назви статистики TCP-проксі, але без роздільника. Вони не змінюють назви кластерів у логах доступу.

Якщо шаблон не містить `%SUBSET_NAME%`, статистика кластерів для всіх підмножин сервісу обʼєднується. Наприклад, щоб назвати статистику вихідного кластера за сервісом і портом:

{{< text syntax=yaml snip_id=outboundClusterStatName >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    outboundClusterStatName: "%SERVICE%_%SERVICE_PORT%"
{{< /text >}}

За такого налаштування назви статистики запитів до сервісу `httpbin` у просторі імен `default` через порт `8000` починатимуться з `cluster.httpbin.default_8000;`, а не з `cluster.outbound|8000||httpbin.default.svc.cluster.local;`.
