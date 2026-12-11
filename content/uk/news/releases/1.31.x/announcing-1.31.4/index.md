---
title: Анонс Istio 1.31.4
linktitle: 1.31.4
subtitle: Патч-реліз
description: Патч-реліз Istio 1.31.4.
publishdate: 2026-11-06
release: 1.31.4
aliases:
    - /news/announcing-1.31.4
---

Цей реліз містить виправлення безпеки. Ця примітка до релізу описує, що змінилося між Istio 1.31.3 та 1.31.4.

{{< relnote >}}

## Оновлення безпеки {#security-update}

Детальнішу інформацію див. у [ISTIO-SECURITY-2026-009](/news/security/istio-security-2026-009).

### CVE Istio {#istio-cves}

- __[CVE-2026-145364](https://nvd.nist.gov/vuln/detail/CVE-2026-145364)__ / __[GHSA-rr2c-p22p-6r9r](https://github.com/istio/istio/security/advisories/GHSA-rr2c-p22p-6r9r)__ (оцінка CVSS 8.2, висока): У режимі ambient помилка пріоритету операторів дозволяла пропустити `PeerAuthentication` з режимом `STRICT` на рівні порту, коли режимом робочого навантаження був `PERMISSIVE` або `DISABLE`, а політикою для всього mesh — `STRICT`. Це дозволяло незашифрованому трафіку досягати порту, який вимагав mTLS. **Подяка**: Цю вразливість виявив і повідомив Ravikanth Reddy.

- __[CVE-2026-145236](https://nvd.nist.gov/vuln/detail/CVE-2026-145236)__ / __[GHSA-7m6f-j3gp-2r53](https://github.com/istio/istio/security/advisories/GHSA-7m6f-j3gp-2r53)__ (оцінка CVSS 6.5, середня): Умова `when` у `AuthorizationPolicy` для `request.headers[:authority]` або `request.headers[host]` зіставлялася з урахуванням регістру, тому запит з іншим регістром імені хоста міг її обійти. Тепер ці умови, як і `hosts`, зіставляються без урахування регістру. **Подяка**: Цю вразливість виявив і повідомив [@akoul](https://github.com/akoul).

- __[CVE-2026-145240](https://nvd.nist.gov/vuln/detail/CVE-2026-145240)__ / __[GHSA-cxwg-46mx-q8hf](https://github.com/istio/istio/security/advisories/GHSA-cxwg-46mx-q8hf)__ (оцінка CVSS 7.4, висока): Нове вхідне зʼєднання, що повторно використовувало четвірку адрес і портів закритого зʼєднання, могло оминути проксі sidecar через збіг із застарілим записом conntrack `ESTABLISHED`. Правило лише для SYN тепер перевіряється перед правилом перенаправлення `ESTABLISHED` як у режимі iptables, так і nftables. **Подяка**: Цю вразливість виявили та повідомили [@ramaraochavali](https://github.com/ramaraochavali), [@akshayreddyb](https://github.com/akshayreddyb), [@Pawan-Bishnoi](https://github.com/Pawan-Bishnoi) та [@deveshkandpal1224](https://github.com/deveshkandpal1224).

- __[CVE-2026-145238](https://nvd.nist.gov/vuln/detail/CVE-2026-145238)__ / __[GHSA-635j-qv98-9275](https://github.com/istio/istio/security/advisories/GHSA-635j-qv98-9275)__ (оцінка CVSS 7.7, висока): Будь-яке робоче навантаження з ідентичністю mesh могло спричинити аварійне завершення istiod, надіславши запит xDS `istio.io/debug` з назвою ресурсу, яку неможливо розібрати як URL. Це призводило до циклічних збоїв панелі управління для всього mesh. Тепер запит відхиляється з `InvalidArgument`. **Подяка**: Цю вразливість виявив і повідомив Alon Lerner з Checkmarx Research.

- __[CVE-2026-144421](https://nvd.nist.gov/vuln/detail/CVE-2026-144421)__ / __[GHSA-8jw7-82jp-wr2c](https://github.com/istio/istio/security/advisories/GHSA-8jw7-82jp-wr2c)__ (оцінка CVSS 6.3, середня): У режимі ambient `AuthorizationPolicy` з порожнім записом `to` або `from`, не відхилена вебхуком валідації, спричиняла циклічні аварійні завершення istiod до видалення політики, зупиняючи розповсюдження конфігурації для всього mesh. Тепер такі записи вважаються порожніми `operation` або `source`, як і для sidecar. **Подяка**: Цю вразливість виявив і повідомив [@r0binak](https://github.com/r0binak).

- __[CVE-2026-145237](https://nvd.nist.gov/vuln/detail/CVE-2026-145237)__ / __[GHSA-gf6w-6mxv-5fj4](https://github.com/istio/istio/security/advisories/GHSA-gf6w-6mxv-5fj4)__ (оцінка CVSS 6.3, середня): У багатокластерних встановленнях проксі міг заявити `CLUSTER_ID` іншого кластера й отримати його секрети `kubernetes://` через SDS. Istiod більше не приймає `CLUSTER_ID` у метаданих вузла, якщо він відрізняється від кластера, за яким перевірено токен проксі. **Подяка**: Цю вразливість виявив і повідомив Yonghwa Lee (Xint by Theori).

- __[CVE-2026-145365](https://nvd.nist.gov/vuln/detail/CVE-2026-145365)__ / __[GHSA-77vw-rg85-wx5x](https://github.com/istio/istio/security/advisories/GHSA-77vw-rg85-wx5x)__ (оцінка CVSS 6.5, середня): Ztunnel панікував під час обробки 55-байтового заголовка `traceparent`, який не містив чотирьох розділених дефісами полів, завершуючи задачу вхідного HBONE-зʼєднання та відкидаючи всі мультиплексовані в ньому потоки. Заголовки правильної довжини, але з некоректною структурою полів також приймалися замість відхилення. Тепер недійсні заголовки `traceparent` ігноруються та генерується новий ідентифікатор трейсу. **Подяка**: Цю вразливість виявив і повідомив [@RaphaelFakhri](https://github.com/RaphaelFakhri).

- __[CVE-2026-145239](https://nvd.nist.gov/vuln/detail/CVE-2026-145239)__ / __[GHSA-9gqj-583v-mpqp](https://github.com/istio/istio/security/advisories/GHSA-9gqj-583v-mpqp)__ (оцінка CVSS 5.6, середня): У waypoint режиму ambient та sidecar, що отримують трафік HBONE, поля `ipBlocks`, `notIpBlocks` і умова `source.ip` політики `AuthorizationPolicy` зіставлялися з адресою внутрішнього слухача Envoy замість IP-адреси клієнта, тому правила `DENY` за цими полями могли не спрацювати та пропустити трафік.

### Інші виправлення безпеки Istio {#other-istio-security-fixes}

- **Виправлено** кешування відповіді періодичним фоновим оновленням резолвера JWKS без перевірки, чи схожа вона на JWKS. Синхронне отримання вже відхиляло відповіді, що не мають структури JWKS (`{"keys": [...]}`), запобігаючи кешуванню та поверненню як JWKS відповіді від ненавмисної внутрішньої точки доступу, на яку вказує `jwksUri` у `RequestAuthentication`. Тепер фонове оновлення виконує ту саму перевірку. **Подяка**: Про проблему повідомили Anthropic та Ada Logics.

## Зміни {#changes}

- **Додано** підтримку слухачів `AUTO_PASSTHROUGH` на east-west gateway режиму ambient (`GatewayClass` `istio-east-west`). Слухач TLS passthrough на порту 15443 або будь-якому порту з параметром `gateway.istio.io/listener-protocol: auto-passthrough` тепер обслуговує міжмережевий трафік sidecar поряд зі слухачем HBONE, тому змішаному mesh з ambient і sidecar більше не потрібні два east-west gateway на кластер. Для цього необхідно увімкнути `AMBIENT_ENABLE_MULTI_NETWORK`. ([Тікет #60887](https://github.com/istio/istio/issues/60887))

- **Виправлено** паніку istiod, коли `outlierDetection` застосовувався до кластера з підстановним знаком динамічного forward-проксі (DFP). ([Тікет #61450](https://github.com/istio/istio/issues/61450))

- **Виправлено** проблему, через яку чарт Helm `istio-cni` не враховував значення `istioOwnedCNIConfigFileName`.

- **Виправлено** проблему, через яку оновлення конфігурації `istio-cni` через чарт Helm не перезапускало `istio-cni` для застосування нових значень.

- **Виправлено** проблему, через яку під час видалення чарту Helm `istio-cni` не видалялася власна конфігурація `istio-cni` або втулок `istio-cni` не видалявся з основної конфігурації CNI.

- **Виправлено** проблему, через яку під час увімкнення власної конфігурації `istio-cni` не очищувалася основна конфігурація CNI.

- **Виправлено** проблему, через яку при зміні назви файлу власної конфігурації `istio-cni` попередній файл не видалявся. ([Тікет #61890](https://github.com/istio/istio/issues/61890))

- **Виправлено** мітки метрик `source_app` та `destination_app`, щоб вони використовували мітку podʼа `app`, коли pod також має `app.kubernetes.io/name`. Починаючи з 1.29.1 вони використовували `app.kubernetes.io/name`, що було регресією від запланованої поведінки. ([Тікет #62280](https://github.com/istio/istio/issues/62280))

- **Виправлено** ситуацію, коли отримання JWKS могло блокувати генерацію xDS. ([Pull Request #62486](https://github.com/istio/istio/pull/62486))

- **Виправлено** зіставлення `ipBlocks` і `notIpBlocks` у `AuthorizationPolicy` на внутрішніх слухачах HBONE waypoint і sidecar, щоб використовувати безпосередню віддалену IP-адресу низхідного клієнта замість внутрішньої адреси Envoy. ([Тікет #62522](https://github.com/istio/istio/issues/62522))

- **Виправлено** проблему, через яку `istio-cni` пропускав очищення podʼа ambient, видаленого разом із простором імен, залишаючи його проксі ztunnel та запис ipset для перевірок хоста.

- **Виправлено** проблему, внесену в Istio 1.31, через яку зміна `ConfigMap` із сертифікатами CA, наприклад `kube-root-ca.crt`, який Kubernetes створює в кожному просторі імен, спричиняла надсилання CDS, LDS, RDS та NDS кожному проксі. Кластери перебудовувалися повністю замість інкрементального оновлення. Як і оновлення `Secret`, ці зміни тепер спричиняють лише надсилання SDS. EDS для них також пропускається. ([Тікет #62523](https://github.com/istio/istio/issues/62523))

- **Виправлено** проблему, через яку оновлення лише метаданих `EndpointSlice`, наприклад запис анотації інструментом GitOps, спричиняло надсилання EDS, а для headless `Service` з не-HTTP портами — надсилання кожному проксі, хоча точки доступу не змінилися.

- **Виправлено** толерування `istiod` лише стандартного taint `cni.istio.io/not-ready`. Коли `taint.name` встановлено у власне значення, розгортання `istiod` тепер толерує цей taint, тому `istiod` можна запланувати на вузли, де він ще присутній. ([Тікет #52073](https://github.com/istio/istio/issues/52073))

- **Виправлено** проблему, через яку оновлення лише метаданих ресурсу конфігурації Istio, наприклад запис анотації інструментом GitOps, спричиняло надсилання, якщо ресурс мав будь-яку мітку чи анотацію `istio.io`, наприклад `istio.io/rev`. Тепер надсилання відбувається лише при зміні специфікації або значення мітки чи анотації `istio.io`.

- **Виправлено** регресію, через яку ресурс `Telemetry` у власному просторі імен waypoint, вибраний за допомогою `targetRefs` або `selector`, не застосовувався, коли waypoint обслуговував `Service` в іншому просторі імен. Налаштовані таким чином журнали доступу, метрики та трейсинг непомітно відкидалися для кожного міжпросторового `Service`, який обробляв waypoint. ([Тікет #61538](https://github.com/istio/istio/issues/61538))
