---
title: "ДІЇ ДЛЯ КОРИСТУВАЧІВ GOOGLE CONTAINER REGISTRY ДО 16 ГРУДНЯ 2026 РОКУ: тести «scream» та перехід на AWS"
description: Що ви можете зробити зі своїми Helm-чартами та ключами підпису, щоб уникнути негативних наслідків від переходу на AWS.
publishdate: 2026-08-21
attribution: Steven Jin (Microsoft), Keith Mattix (Solo.io)
keywords: [Istio,Container Registry,Helm]
---

{{< warning >}}
Цей допис оновлено: 16 грудня 2026 року о 15:00 UTC ми остаточно виведемо з експлуатації реєстри `gcr.io/istio-release` і `registry.istio.io/release`, а також сховище `https://istio-release.storage.googleapis.com/`.
{{< /warning >}}

Цього року Istio мігрує всю нашу інфраструктуру з Google Cloud Platform до Amazon Web Services і Cloudflare через зміни в нашій моделі фінансування. У цьому дописі описано перехід наших контейнерних образів, Helm-чартів, інших артефактів релізу (RPM, DEB, вихідного коду, документів SPDX, `istioctl` і ліцензій), ключів підпису та **майбутніх тестів «scream», під час яких ми тимчасово вимкнемо доступ до всіх артефактів, розміщених у GCP**.

## Образи контейнерів {#container-images}

У [попередньому дописі в блозі](/blog/2026/retirement-of-gcr.io-follow-up/) ми оголосили, що реєстри контейнерів `gcr.io/istio-release` та `registry.istio.io` будуть виведені з експлуатації в грудні 2026 року, і ми будемо публікувати образи контейнерів Istio лише на Docker Hub. Починаючи з Istio 1.31, ми будемо публікувати образи контейнерів Istio лише на `docker.io/istio`. Детальніше про міграцію з `gcr.io/istio-release` та `registry.istio.io` див. у [попередньому дописі в блозі](/blog/2026/retirement-of-gcr.io-follow-up/).

## Helm-чарти та інші артефакти релізу {#helm-charts-and-other-release-artifacts}

Історично Istio публікував Helm-чарти на `https://istio-release.storage.googleapis.com/charts`, а також `gcr.io/istio-release/charts` як OCI-артефакти. Подібним чином ми публікували інші артефакти релізу (RPM, DEB, вихідний код, документи SPDX, `istioctl` і ліцензії) на `https://istio-release.storage.googleapis.com/releases`. Helm-чарти та інші артефакти релізу буде видалено з цих місць 16 грудня 2026 року о 15:00 UTC. Усі Helm-чарти всіх версій Istio наразі доступні на `https://blob.istio.io/istio-release/charts`, і ми продовжимо публікувати їх там у найближчому майбутньому. Усі OCI Helm-чарти всіх версій Istio наразі доступні на `ghcr.io/istio/release/charts`, і ми продовжимо публікувати їх там у найближчому майбутньому. Усі інші артефакти релізу всіх версій Istio наразі доступні на `https://blob.istio.io/istio-release/releases`, і ми продовжимо публікувати їх там у найближчому майбутньому. Istio 1.30 буде останньою мінорною версією з Helm-чартами, OCI Helm-чартами та образами, опублікованими на `gcr.io/istio-release`, `registry.istio.io/release` та `https://istio-release.storage.googleapis.com/charts`. Istio 1.31 **не** матиме Helm-чартів, OCI Helm-чартів або образів, опублікованих на `gcr.io/istio-release/`, `registry.istio.io/release` та `https://istio-release.storage.googleapis.com/charts`. Більше інформації буде в нотатках до релізу.

## Ключі підпису {#signing-keys}

Внаслідок нашої міграції ми змінимо наші пари публічних/приватних ключів. Старий публічний ключ ми й надалі розміщуватимемо за адресою `https://istio.io/misc/istio-key.pub` у найближчому майбутньому. Проте новіші образи будуть підписані новим ключем, відповідний публічний ключ якого буде доступний за адресою `https://istio.io/misc/istio-key-v2.pub`.

Очікується, що для кожного релізу будуть використовуватися такі ключі підпису:

| Версія | Публічний ключ підпису |
| --------- | ------------- |
| 1.18.x - 1.30.x | `https://istio.io/misc/istio-key.pub` |
| 1.31.0 | `https://istio.io/misc/istio-key.pub` |
| 1.31.1+ | `https://istio.io/misc/istio-key-v2.pub` |

## Тести scream та що вам потрібно зробити {#scream-tests-and-what-you-need-to-do}

Ми проведемо серію «scream»-тестів, під час яких тимчасово буде вимкнено доступ до `gcr.io/istio-release`, `registry.istio.io/release` та `https://istio-release.storage.googleapis.com/`. Перший scream-тест відбудеться 15 вересня 2026 року з 15:00 до 16:00 UTC. Другий — 13 жовтня 2026 року з 15:00 до 18:00 UTC. Третій — 17 листопада 2026 року з 15:00 до 21:00 UTC. Четвертий і останній scream-тест триватиме з 15:00 UTC 8 грудня 2026 року до 15:00 UTC 9 грудня 2026 року.

Доступ до образів, Helm-чартів та інших артефактів релізу буде остаточно вимкнено 16 грудня 2026 року о 15:00 UTC.

Якщо ви використовуєте `registry.istio.io/release` або `gcr.io/istio-release`, вам слід якомога швидше перейти на `docker.io/istio` або кеш із можливістю pull-through. Якщо ви встановлюєте Istio за допомогою Helm-чартів з `https://istio-release.storage.googleapis.com/charts`, вам слід якомога швидше перейти на `https://blob.istio.io/istio-release/charts`. Якщо ви встановлюєте Istio за допомогою OCI Helm-чартів з `gcr.io/istio-release/charts`, вам слід якомога швидше перейти на `ghcr.io/istio/release/charts`. Якщо ви перевіряєте підпис образів Istio, стежте за тим, який ключ підпису використовується для вашої версії Istio, і відповідно оновлюйте свій публічний ключ. Вам слід завершити міграцію якомога швидше, щоб уникнути будь-яких перебоїв у ваших розгортаннях Istio.
