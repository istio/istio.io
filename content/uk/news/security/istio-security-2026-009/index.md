---
title: ISTIO-SECURITY-2026-009
subtitle: Бюлетень безпеки
description: Виправлення безпеки Istio для обходу авторизації та mTLS у режимі ambient, обходу перехоплення трафіку sidecar і відмови в обслуговуванні istiod та ztunnel.
cves: [CVE-2026-145364, CVE-2026-145236, CVE-2026-145240, CVE-2026-145238, CVE-2026-144421, CVE-2026-145237, CVE-2026-145365, CVE-2026-145239]
cvss: "8.2"
vector: "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:L/A:N"
releases: ["1.31.0 to 1.31.3", "1.30.0 to 1.30.7"]
publishdate: 2026-11-06
keywords: [CVE]
skip_seealso: true
---

{{< security_bulletin >}}

## CVE {#cve}

### CVE Istio {#istio-cves}

- __[CVE-2026-145364](https://nvd.nist.gov/vuln/detail/CVE-2026-145364)__ / __[GHSA-rr2c-p22p-6r9r](https://github.com/istio/istio/security/advisories/GHSA-rr2c-p22p-6r9r)__ (оцінка CVSS 8.2, висока): У режимі ambient помилка пріоритету операторів дозволяла пропустити `PeerAuthentication` з режимом `STRICT` на рівні порту, коли режимом робочого навантаження був `PERMISSIVE` або `DISABLE`, а політикою для всього mesh — `STRICT`. Це дозволяло незашифрованому трафіку досягати порту, який вимагав mTLS.
  Повідомив Ravikanth Reddy.
- __[CVE-2026-145236](https://nvd.nist.gov/vuln/detail/CVE-2026-145236)__ / __[GHSA-7m6f-j3gp-2r53](https://github.com/istio/istio/security/advisories/GHSA-7m6f-j3gp-2r53)__ (оцінка CVSS 6.5, середня): Умова `when` у `AuthorizationPolicy` для `request.headers[:authority]` або `request.headers[host]` зіставлялася з урахуванням регістру, тому запит з іншим регістром імені хоста міг її обійти.
  Повідомив [@akoul](https://github.com/akoul).
- __[CVE-2026-145240](https://nvd.nist.gov/vuln/detail/CVE-2026-145240)__ / __[GHSA-cxwg-46mx-q8hf](https://github.com/istio/istio/security/advisories/GHSA-cxwg-46mx-q8hf)__ (оцінка CVSS 7.4, висока): Нове вхідне зʼєднання, що повторно використовувало четвірку адрес і портів закритого зʼєднання, могло оминути проксі sidecar через збіг із застарілим записом conntrack `ESTABLISHED`.
  Повідомили [@ramaraochavali](https://github.com/ramaraochavali), [@akshayreddyb](https://github.com/akshayreddyb), [@Pawan-Bishnoi](https://github.com/Pawan-Bishnoi) та [@deveshkandpal1224](https://github.com/deveshkandpal1224).
- __[CVE-2026-145238](https://nvd.nist.gov/vuln/detail/CVE-2026-145238)__ / __[GHSA-635j-qv98-9275](https://github.com/istio/istio/security/advisories/GHSA-635j-qv98-9275)__ (оцінка CVSS 7.7, висока): Будь-яке робоче навантаження з ідентичністю mesh могло спричинити аварійне завершення istiod, надіславши запит xDS `istio.io/debug` з назвою ресурсу, яку неможливо розібрати як URL. Це призводило до циклічних збоїв панелі управління для всього mesh.
  Повідомив Alon Lerner з Checkmarx Research.
- __[CVE-2026-144421](https://nvd.nist.gov/vuln/detail/CVE-2026-144421)__ / __[GHSA-8jw7-82jp-wr2c](https://github.com/istio/istio/security/advisories/GHSA-8jw7-82jp-wr2c)__ (оцінка CVSS 6.3, середня): У режимі ambient `AuthorizationPolicy` з порожнім записом `to` або `from`, не відхилена вебхуком валідації, спричиняла циклічні аварійні завершення istiod до видалення політики.
  Повідомив [@r0binak](https://github.com/r0binak).
- __[CVE-2026-145237](https://nvd.nist.gov/vuln/detail/CVE-2026-145237)__ / __[GHSA-gf6w-6mxv-5fj4](https://github.com/istio/istio/security/advisories/GHSA-gf6w-6mxv-5fj4)__ (оцінка CVSS 6.3, середня): У багатокластерних встановленнях проксі міг заявити `CLUSTER_ID` іншого кластера й отримати його секрети `kubernetes://` через SDS.
  Повідомив Yonghwa Lee (Xint by Theori).
- __[CVE-2026-145365](https://nvd.nist.gov/vuln/detail/CVE-2026-145365)__ / __[GHSA-77vw-rg85-wx5x](https://github.com/istio/istio/security/advisories/GHSA-77vw-rg85-wx5x)__ (оцінка CVSS 6.5, середня): Ztunnel панікував під час обробки 55-байтового заголовка `traceparent`, який не містив чотирьох розділених дефісами полів, відкидаючи всі потоки, мультиплексовані в цьому вхідному HBONE-зʼєднанні.
  Повідомив [@RaphaelFakhri](https://github.com/RaphaelFakhri).
- __[CVE-2026-145239](https://nvd.nist.gov/vuln/detail/CVE-2026-145239)__ / __[GHSA-9gqj-583v-mpqp](https://github.com/istio/istio/security/advisories/GHSA-9gqj-583v-mpqp)__ (оцінка CVSS 5.6, середня): У waypoint режиму ambient та sidecar, що отримують трафік HBONE, поля `ipBlocks`, `notIpBlocks` і умова `source.ip` політики `AuthorizationPolicy` зіставлялися з адресою внутрішнього слухача Envoy замість IP-адреси клієнта, тому правила `DENY` за цими полями могли не спрацювати та пропустити трафік.
  Повідомив [@adilfulara](https://github.com/adilfulara).

### Інші виправлення безпеки Istio {#other-istio-security-fixes}

- Періодичне фонове оновлення резолвера JWKS кешувало отриману відповідь без перевірки, чи схожа вона на JWKS. Тепер фонове оновлення виконує ту саму перевірку, що й синхронне отримання.
  Повідомили Anthropic та Ada Logics.

## Чи це впливає на мене? {#am-i-impacted}

- **Режим ambient:** Ви потенційно зазнаєте впливу `GHSA-rr2c-p22p-6r9r` та `GHSA-8jw7-82jp-wr2c`, якщо використовуєте режим ambient з ресурсами `PeerAuthentication` або `AuthorizationPolicy` відповідно.
- **Авторизація:** Ви потенційно зазнаєте впливу `GHSA-7m6f-j3gp-2r53`, якщо використовуєте умови `AuthorizationPolicy` для `request.headers[:authority]` або `request.headers[host]`. Ви потенційно зазнаєте впливу `GHSA-9gqj-583v-mpqp`, якщо використовуєте `ipBlocks`, `notIpBlocks` або `source.ip` у політиках для waypoint режиму ambient або sidecar, що отримують трафік HBONE. Як тимчасовий спосіб обходу використовуйте натомість `remoteIpBlocks`, `notRemoteIpBlocks` та `remote.ip`.
- **Перехоплення sidecar:** Ви потенційно зазнаєте впливу `GHSA-cxwg-46mx-q8hf`, якщо використовуєте перехоплення трафіку sidecar за допомогою iptables або nftables.
- **Мультикластер:** Ви потенційно зазнаєте впливу `GHSA-gf6w-6mxv-5fj4`, якщо використовуєте багатокластерні встановлення.
- **Відмова в обслуговуванні:** Усі встановлення потенційно зазнають впливу `GHSA-635j-qv98-9275`, а встановлення в режимі ambient — впливу `GHSA-77vw-rg85-wx5x`.

## Заходи з усунення {#mitigation}

- Для користувачів Istio 1.31: оновіться до **1.31.4** або пізнішої версії.
- Для користувачів Istio 1.30: оновіться до **1.30.8** або пізнішої версії.
- Докладніше про вразливості та способи їх усунення див. в інформації про кожен GHSA вище.
