---
title: Egress gateways
description: Керуйте трафіком, що виходить з mesh, і спостерігайте за ним за допомогою waypoint як egress gateway.
weight: 45
keywords: [ambient,egress,gateway,serviceentry,waypoint]
owner: istio/wg-networking-maintainers
test: yes
---

Egress gateway — це виділений проксі, через який має проходити весь вихідний трафік до зовнішніх сервісів. Він забезпечує єдину точку виходу трафіку з mesh, яку можна перевірити, і в якій можна застосовувати політики авторизації, увімкнути спостережуваність та ініціювати TLS.

У {{< gloss "sidecar" >}}режимі sidecar{{< /gloss >}} налаштування egress gateway для одного хоста вимагає узгодження пʼяти окремих обʼєктів: `ServiceEntry`, `Gateway`, двох ресурсів `HTTPRoute` (один спрямовує трафік mesh до gateway, інший — від gateway до точки призначення) та `DestinationRule`. Для кожного нового зовнішнього хоста більшу частину цієї роботи доводиться повторювати.

У {{< gloss "ambient" >}}режимі ambient{{< /gloss >}} {{< gloss "waypoint" >}}waypoint-проксі{{< /gloss >}} природно виконує роль egress gateway. Ztunnel автоматично спрямовує трафік до waypoint сервісу, перш ніж переслати його до точки призначення. Якщо розмістити [`ServiceEntry`](/docs/reference/config/networking/service-entry/) у просторі імен, зареєстрованому для використання waypoint, увесь трафік mesh до цього зовнішнього хоста автоматично проходитиме через waypoint без додаткових правил маршрутизації.

## Перш ніж почати {#before-you-begin}

- Встановіть Istio з [увімкненим режимом ambient](/docs/ambient/install/).
- Розгорніть робоче навантаження, яке використовуватиметься як джерело трафіку. Для цього підходить приклад [curl]({{< github_tree >}}/samples/curl):

    {{< text syntax=bash snip_id=deploy_curl >}}
    $ kubectl apply -f @samples/curl/curl.yaml@
    {{< /text >}}

- Позначте простір імен робочого навантаження міткою режиму ambient, щоб ztunnel перехоплював його трафік:

    {{< text syntax=bash snip_id=label_default_ambient >}}
    $ kubectl label namespace default istio.io/dataplane-mode=ambient
    {{< /text >}}

## Налаштування простору імен для вихідного трафіку {#set-up-the-egress-namespace}

Створіть окремий простір імен для ресурсів вихідного трафіку. Відокремлення визначень зовнішніх сервісів та їхніх політик від просторів імен застосунків спрощує адміністрування та зменшує масштаб наслідків помилок конфігурації.

{{< text syntax=bash snip_id=create_egress_ns >}}
$ kubectl create namespace istio-egress
$ kubectl label namespace istio-egress istio.io/dataplane-mode=ambient
{{< /text >}}

## Розгортання waypoint для вихідного трафіку {#deploy-the-egress-waypoint}

Розгорніть waypoint-проксі у просторі імен для вихідного трафіку та зареєструйте цей простір імен для його використання. Прапорець `--enroll-namespace` додає до простору імен мітку `istio.io/use-waypoint`, тому трафік до кожного визначеного в ньому сервісу, включно з тими, що визначені за допомогою `ServiceEntry`, буде спрямовано через waypoint.

{{< boilerplate gateway-api-install-crds >}}

{{< text syntax=bash snip_id=apply_egress_waypoint >}}
$ istioctl waypoint apply --for service --enroll-namespace --namespace istio-egress
✅ waypoint istio-egress/waypoint applied
✅ namespace istio-egress labeled with "istio.io/use-waypoint: waypoint"
{{< /text >}}

Переконайтеся, що waypoint готовий:

{{< text syntax=bash snip_id=wait_egress_waypoint >}}
$ istioctl waypoint list -n istio-egress
NAME       REVISION  TRAFFIC TYPE  PROGRAMMED
waypoint   default   service       True
{{< /text >}}

## Визначення зовнішнього сервісу {#define-an-external-service}

Створіть `ServiceEntry` у просторі імен для вихідного трафіку, щоб представити зовнішній хост. Оскільки простір імен зареєстровано для використання waypoint, ztunnel автоматично спрямовує весь трафік mesh до цього хоста через waypoint. Стандартно `ServiceEntry` видимий у всьому кластері (`exportTo: *`), тому ztunnel на кожному вузлі визначає waypoint у `istio-egress` для `httpbin.org` без додаткової конфігурації.

{{< text syntax=bash snip_id=apply_serviceentry >}}
$ kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1
kind: ServiceEntry
metadata:
  name: httpbin-org
  namespace: istio-egress
spec:
  hosts:
  - httpbin.org
  ports:
  - number: 80
    name: http
    protocol: HTTP
  resolution: DNS
EOF
{{< /text >}}

## Перевірка маршрутизації трафіку через waypoint для вихідного трафіку {#verify-traffic-routes-through-the-egress-waypoint}

Надішліть запит з podʼа curl до зовнішнього хоста та переконайтеся, що він досягає точки призначення:

{{< text syntax=bash snip_id=verify_egress_traffic >}}
$ kubectl exec deploy/curl -- curl -s -o /dev/null -w "%{http_code}" http://httpbin.org/get
200
{{< /text >}}

Щоб переконатися, що трафік пройшов через waypoint, перевірте статистику Envoy цього waypoint:

{{< text syntax=bash snip_id=check_waypoint_logs >}}
$ kubectl exec -n istio-egress deploy/waypoint -c istio-proxy -- pilot-agent request GET stats | grep upstream_rq_total
{{< /text >}}

Ненульове значення `upstream_rq_total` (кількості запитів, які waypoint переслав до upstream) підтверджує, що waypoint виконує роль egress gateway.

{{< warning >}}
Реєстрація простору імен спрямовує трафік через waypoint, але не запобігає прямому проходженню трафіку, якщо waypoint недоступний. Якщо контроль вихідного трафіку є вимогою безпеки, додайте `AuthorizationPolicy`, яка дозволяє лише ідентичність waypoint і застосовується ztunnel на рівні L4. Див. [Вимога проходження трафіку через waypoint](/docs/ambient/usage/waypoint/#require-waypoint).
{{< /warning >}}

## Застосування політик доступу {#enforce-access-policies}

Оскільки трафік проходить через waypoint, ви можете привʼязати політики авторизації рівня 7 безпосередньо до `ServiceEntry`. Наведена нижче політика дозволяє будь-якому джерелу надсилати запити `GET` лише до `/get`:

{{< text syntax=bash snip_id=apply_authz_policy >}}
$ kubectl apply -f - <<EOF
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: httpbin-org
  namespace: istio-egress
spec:
  targetRefs:
  - kind: ServiceEntry
    group: networking.istio.io
    name: httpbin-org
  action: ALLOW
  rules:
  - to:
    - operation:
        methods: ["GET"]
        paths: ["/get"]
EOF
{{< /text >}}

Після застосування політики перевірте, що дозволені запити виконуються успішно:

{{< text syntax=bash snip_id=verify_allowed_request >}}
$ kubectl exec deploy/curl -- curl -s -o /dev/null -w "%{http_code}" http://httpbin.org/get
200
{{< /text >}}

Переконайтеся, що заборонений запит відхиляється:

{{< text syntax=bash snip_id=verify_denied_request >}}
$ kubectl exec deploy/curl -- curl -s -o /dev/null -w "%{http_code}" -X POST http://httpbin.org/post
403
{{< /text >}}

## Ініціювання TLS на egress gateway {#originate-tls-at-the-egress-gateway}

Podʼи застосунків можуть надсилати незашифрований HTTP-трафік до egress gateway; gateway переходить на HTTPS перед пересиланням трафіку до зовнішнього хоста. Це зосереджує керування обліковими даними TLS на gateway та позбавляє потреби розподіляти сертифікати до кожного podʼа застосунку.

Оновіть `ServiceEntry`, щоб зіставити порт для незашифрованого трафіку з портом TLS, і додайте `DestinationRule` для ініціювання TLS-зʼєднання:

{{< text syntax=bash snip_id=apply_tls_origination >}}
$ kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1
kind: ServiceEntry
metadata:
  name: httpbin-org
  namespace: istio-egress
spec:
  hosts:
  - httpbin.org
  ports:
  - number: 80
    name: http
    protocol: HTTP
    targetPort: 443
  resolution: DNS
---
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: httpbin-org-tls
  namespace: istio-egress
spec:
  host: httpbin.org
  trafficPolicy:
    tls:
      mode: SIMPLE
EOF
{{< /text >}}

Переконайтеся, що застосунок і надалі отримує відповідь, яку gateway тепер отримує через HTTPS:

{{< text syntax=bash snip_id=verify_tls_origination >}}
$ kubectl exec deploy/curl -- curl -s http://httpbin.org/get | head -5
{{< /text >}}

{{< tip >}}
ztunnel автоматично забезпечує mTLS між podʼом застосунку та waypoint для вихідного трафіку. Наведене тут `DestinationRule` керує лише вихідним TLS-зʼєднанням від waypoint до зовнішнього хоста.
{{< /tip >}}

## Додавання зовнішнього сервісу без ініціювання TLS {#add-an-external-service-without-tls-origination}

Щоб зробити додаткові зовнішні хости доступними через той самий waypoint для вихідного трафіку, створіть ще один `ServiceEntry` у тому самому просторі імен. Додаткова конфігурація waypoint не потрібна, оскільки простір імен вже зареєстровано:

{{< text syntax=bash snip_id=apply_second_serviceentry >}}
$ kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1
kind: ServiceEntry
metadata:
  name: example-com
  namespace: istio-egress
spec:
  hosts:
  - example.com
  ports:
  - number: 80
    name: http
    protocol: HTTP
  resolution: DNS
EOF
{{< /text >}}

Переконайтеся, що трафік до нового хоста також проходить через waypoint:

{{< text syntax=bash snip_id=verify_second_serviceentry >}}
$ kubectl exec deploy/curl -- curl -s -o /dev/null -w "%{http_code}" http://example.com
200
{{< /text >}}

Трафік до кожного `ServiceEntry` у просторі імен автоматично спрямовується через waypoint, і кожен з них може мати власну `AuthorizationPolicy`.

## Очищення {#cleanup}

{{< text syntax=bash snip_id=cleanup >}}
$ kubectl delete namespace istio-egress
$ kubectl delete -f @samples/curl/curl.yaml@
$ kubectl label namespace default istio.io/dataplane-mode-
{{< /text >}}

## Див. також {#see-also}

- [Налаштування waypoint-проксі](/docs/ambient/usage/waypoint/): загальні відомості про розгортання waypoint та реєстрацію для його використання
- [Вимога проходження трафіку через waypoint](/docs/ambient/usage/waypoint/#require-waypoint): запобігання обходу waypoint вихідним трафіком
- [Видимість ServiceEntry](/docs/ambient/usage/serviceentry-visibility/): керування тим, які простори імен можуть виявляти кожен `ServiceEntry`
- [Використання функцій 7-го рівня](/docs/ambient/usage/l7-features/): повний перелік політик і маршрутів L7, доступних на waypoint
- [Egress gateways (режим sidecar)](/docs/tasks/traffic-management/egress/egress-gateway/): відповідна конфігурація в режимі sidecar для порівняння
