---
title: ISTIO-SECURITY-2026-010
subtitle: Бюлетень безпеки
description: Виправлення безпеки Istio для відмови в обслуговуванні istiod, підміни ідентичності робочого навантаження, обходу авторизації в режимі ambient і проблем із внутрішніми анотаціями.
cves: [CVE-2026-145368, CVE-2026-145366, CVE-2026-145372, CVE-2026-145370, CVE-2026-145371, CVE-2026-145367, CVE-2026-145369]
cvss: "8.6"
vector: "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:N/I:N/A:H"
releases: ["1.32.0", "1.31.0 to 1.31.4", "1.30.0 to 1.30.8"]
publishdate: 2026-12-02
keywords: [CVE]
skip_seealso: true
---

{{< security_bulletin >}}

## CVE {#cve}

### CVE Istio {#istio-cves}

- __[CVE-2026-145368](https://nvd.nist.gov/vuln/detail/CVE-2026-145368)__ / __[GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (оцінка CVSS 8.6, висока): xDS NACK для типу, на який потік ніколи не підписувався, змушував istiod розіменовувати нульовий ресурс спостереження та завершувати роботу. Запит не потребував облікових даних на порту 15010 або потребував будь-якої ідентичності робочого навантаження на порту 15012. Повторення запиту утримувало панель управління недоступною, порушуючи розповсюдження конфігурації, видачу сертифікатів і роботу вебхуків інʼєкції та валідації в усьому mesh.
  Повідомив [@ryu11235](https://github.com/ryu11235).
- __[CVE-2026-145366](https://nvd.nist.gov/vuln/detail/CVE-2026-145366)__ / __[GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (оцінка CVSS 8.2, висока): Коли Istio використовував зовнішній підписувач, який копіює альтернативні імена субʼєкта CSR до виданого сертифіката, робоче навантаження могло отримати сертифікат зі своєю реальною ідентичністю та другою ідентичністю, прихованою в неправильно закодованому SAN. Istiod автентифікував навантаження як цей інший обліковий запис сервісу, що залежно від його RBAC могло розкрити приватний ключ TLS іншого простору імен через SDS і, у задокументованій конфігурації `istio-csr`, ключ підпису CA mesh.
  Повідомив Dave Aitel, OpenAI Security Research.
- __[CVE-2026-145372](https://nvd.nist.gov/vuln/detail/CVE-2026-145372)__ / __[GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (оцінка CVSS 7.7, висока): Коли підтримку Kubernetes Gateway API було вимкнено (`PILOT_ENABLE_GATEWAY_API=false`), користувач з дозволами в межах простору імен міг спричинити циклічне аварійне завершення istiod, додавши мітку `gateway.networking.k8s.io/gateway-name` до podʼа робочого навантаження mesh або створивши Istio `Gateway`, TLS `credentialName` якого посилається на `Secret` в іншому просторі імен.
  Повідомив [Marco Cadetg](https://github.com/domcyrus).
- __[CVE-2026-145370](https://nvd.nist.gov/vuln/detail/CVE-2026-145370)__ / __[GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (оцінка CVSS 7.7, висока): Istiod читав відповіді JWKS та OpenID discovery без обмеження розміру. Субʼєкт, який міг створювати або оновлювати `RequestAuthentication`, міг спрямувати його `jwksUri` або видавця до точки доступу, що повертала довільно велику відповідь. Це спричиняло завершення istiod через брак памʼяті та порушувало розповсюдження конфігурації в усьому mesh.
  Повідомив [@Reload3d](https://github.com/Reload3d).
- __[CVE-2026-145371](https://nvd.nist.gov/vuln/detail/CVE-2026-145371)__ / __[GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (оцінка CVSS 7.7, висока): Користувач, який міг створити `ServiceEntry` у просторі імен, зареєстрованому для використання waypoint, міг спричинити аварійне завершення istiod за допомогою `ServiceEntry` з `DNS` або `DNS_ROUND_ROBIN` без точок доступу, викликавши відмову в обслуговуванні панелі управління для всього mesh.
  Повідомив [@Kuromesi](https://github.com/Kuromesi).
- __[CVE-2026-145367](https://nvd.nist.gov/vuln/detail/CVE-2026-145367)__ / __[GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (оцінка CVSS 6.8, середня): У режимі ambient ztunnel не застосовував поля `trustDomains` і `notTrustDomains` або умову `source.trustDomain` у `AuthorizationPolicy` та не розгортав псевдоніми доменів довіри в `principals`, `notPrincipals` та умові `source.principal`. Унаслідок цього політика `DENY` могла не застосуватися, а політика `ALLOW` — пропустити ідентичності, які мала виключати. На sidecar і waypoint-проксі це не впливало.
  Повідомив [Kadirhan Emre Memis](https://github.com/kassvl).
- __[CVE-2026-145369](https://nvd.nist.gov/vuln/detail/CVE-2026-145369)__ / __[GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (оцінка CVSS 6.4, середня): Ресурси Istio могли містити анотації `internal.istio.io/gateway-semantics` та `internal.istio.io/service-account-name`, зарезервовані для внутрішнього використання, які можна було використати для зміни поведінки валідації або підвищення привілеїв. Тепер вони відхиляються під час валідації та ігноруються istiod під час читання з кластера.
  Повідомив [Maoyi Xie](https://github.com/maoyixie).

### Інші виправлення безпеки Istio {#other-istio-security-fixes}

- Механізм підміни ідентичності довіреним вузлом CA Istio (`CA_TRUSTED_NODE_ACCOUNTS`) приймав підмінювану ідентичність у будь-якому домені довіри SPIFFE. Тепер приймається лише налаштований домен довіри mesh.
  Повідомив eric-owo.

## Чи це впливає на мене? {#am-i-impacted}

- **Відмова в обслуговуванні:** Усі встановлення потенційно зазнають впливу `GHSA-r567-vfff-9c27`. Ви потенційно зазнаєте впливу `GHSA-vwc3-94w5-r373`, якщо встановили `PILOT_ENABLE_GATEWAY_API=false`; `GHSA-7vw6-2xxx-fch6`, якщо недовірені користувачі можуть створювати або оновлювати ресурси `RequestAuthentication`; і `GHSA-g435-phf9-7g5m`, якщо використовуєте waypoint і недовірені користувачі можуть створювати ресурси `ServiceEntry`.
- **Ідентичність робочого навантаження:** Ви потенційно зазнаєте впливу `GHSA-jjv7-h974-mjch`, якщо використовуєте зовнішній підписувач, який копіює альтернативні імена субʼєкта CSR до виданого сертифіката, наприклад `istio-csr` із CA Issuer cert-manager.
- **Авторизація в режимі ambient:** Ви потенційно зазнаєте впливу `GHSA-2crx-44xc-8wq7`, якщо ресурси `AuthorizationPolicy`, які застосовує ztunnel, використовують поля чи умови доменів довіри або ідентичності, що покладаються на псевдоніми доменів довіри. Виправлення змінює зіставлення трафіку з цими політиками, тому перегляньте їх перед оновленням. Див. [анонс релізу 1.32.1](/news/releases/1.32.x/announcing-1.32.1).
- **Внутрішні анотації:** Ви потенційно зазнаєте впливу `GHSA-94hp-7c48-x2x3`, якщо недовірені користувачі можуть створювати ресурси Istio.

## Заходи з усунення {#mitigation}

- Для користувачів Istio 1.32: оновіться до **1.32.1** або пізнішої версії.
- Для користувачів Istio 1.31: оновіться до **1.31.5** або пізнішої версії.
- Для користувачів Istio 1.30: оновіться до **1.30.9** або пізнішої версії.
- Докладніше про вразливості та способи їх усунення див. в інформації про кожен GHSA вище.
