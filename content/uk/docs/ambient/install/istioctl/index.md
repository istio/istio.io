---
title: Встановлення за допомогою istioctl
description: Встановіть Istio з підтримкою режиму ambient за допомогою інструмента командного рядка istioctl.
weight: 10
keywords: [istioctl,ambient]
owner: istio/wg-environments-maintainers
test: yes
---

{{< tip >}}
Дотримуйтесь цього посібника, щоб встановити та налаштувати Istio mesh з підтримкою режиму ambient. Якщо ви новачок в Istio і хочете лише спробувати його, скористайтеся [інструкціями швидкого старту](/docs/ambient/getting-started).
{{< /tip >}}

Цей посібник зі встановлення використовує інструмент командного рядка [istioctl](/docs/reference/commands/istioctl/). `istioctl`, як і інші способи встановлення, надає багато можливостей для налаштування. Крім того, він перевіряє введені користувачем дані, допомагаючи запобігти помилкам під час встановлення, і містить інструменти для аналізу та налаштування після встановлення.

Використовуючи ці інструкції, ви можете вибрати будь-який з вбудованих
[профілів конфігурації](/docs/setup/additional-setup/config-profiles/)
та додатково налаштувати конфігурацію відповідно до ваших потреб.

Команда `istioctl` підтримує повний API [`IstioOperator`](/docs/reference/config/istio.operator.v1alpha1/): окремі параметри можна задавати опціями командного рядка або передати YAML-файл, що містить ресурс `IstioOperator` {{<gloss CRD>}}custom resource{{</gloss>}}.

## Попередні вимоги {#prerequisites}

Перед початком, перевірте наступні вимоги:

1. [Завантажте реліз Istio](/docs/setup/additional-setup/download-istio-release/).
1. Виконайте будь-які необхідні [платформо-специфічні налаштування](/docs/ambient/install/platform-prerequisites/).

## Встановлення або оновлення CRD API шлюзу Kubernetes {#install-or-upgrade-the-kubernetes-gateway-api-crds}

{{< boilerplate gateway-api-install-crds >}}

## Встановлення Istio з профілем ambient {#install-istio-using-the-ambient-profile}

`istioctl` підтримує кілька [профілів конфігурації](/docs/setup/additional-setup/config-profiles/) із різними стандартними параметрами, які можна налаштувати відповідно до потреб вашого продуктивного середовища. Підтримку режиму ambient включено до профілю `ambient`. Щоб встановити Istio, виконайте команду:

{{< text syntax=bash snip_id=install_ambient >}}
$ istioctl install --set profile=ambient --skip-confirmation
{{< /text >}}

Ця команда встановлює профіль `ambient` у кластер, визначений у вашій конфігурації Kubernetes.

## Налаштування та зміна профілів {#configure-and-modify-profiles}

API встановлення Istio описано в [довіднику API `IstioOperator`](/docs/reference/config/istio.operator.v1alpha1/). Щоб змінити окремі параметри встановлення, використовуйте опцію `--set` команди `istioctl install` або вкажіть власний файл конфігурації за допомогою `-f`.

Докладні відомості про використання та налаштування `istioctl` наведено в [документації зі встановлення sidecar](/docs/setup/install/istioctl/).

## Видалення Istio {#uninstall-istio}

{{< warning >}}
Перш ніж видаляти Istio, вилучіть усі робочі навантаження з панелі даних ambient, поки ztunnel та CNI Istio ще працюють. Приберіть мітку `istio.io/dataplane-mode=ambient` з залучених просторів імен і окремо позначених podʼів. Приклад наведено в розділі [Вилучення простору імен із панелі даних ambient](/docs/ambient/getting-started/cleanup/#remove-the-namespace-from-the-ambient-data-plane). Видалення ztunnel або CNI Istio не прибирає наявні правила перенаправлення трафіку з залучених podʼів, що може порушити їхнє мережеве зʼєднання.
{{< /warning >}}

Щоб повністю видалити Istio з кластера, виконайте команду:

{{< text syntax=bash snip_id=uninstall >}}
$ istioctl uninstall --purge -y
{{< /text >}}

{{< warning >}}
Опціональний прапорець `--purge` видалить всі ресурси Istio, включаючи ресурси кластерного рівня, які можуть бути спільними з іншими панелями управління Istio.
{{< /warning >}}

Або, щоб видалити лише певну панель управління Istio, виконайте команду:

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall <ваші оригінальні параметри установки>
{{< /text >}}

Простір імен панелі управління (наприклад, `istio-system`) стандартно не видаляється. Якщо він більше не потрібен, видаліть його командою:

{{< text syntax=bash snip_id=remove_namespace >}}
$ kubectl delete namespace istio-system
{{< /text >}}

## Генерація маніфесту перед встановленням {#generate-a-manifest-before-installation}

Щоб згенерувати маніфест перед встановленням Istio, скористайтеся підкомандою `manifest generate`. Наприклад, ця команда створює маніфест профілю `default`, який можна встановити за допомогою `kubectl`:

{{< text syntax=bash snip_id=none >}}
$ istioctl manifest generate > $HOME/generated-manifest.yaml
{{< /text >}}

Згенерований маніфест дає змогу перевірити, що саме буде встановлено, і відстежувати зміни в ньому з часом. Ресурс `IstioOperator` містить повну конфігурацію користувача й достатній для її відстеження, а вивід `manifest generate` також фіксує можливі зміни в базових чартах. Тому його можна використовувати для відстеження фактично встановлених ресурсів.

{{< tip >}}
Передавайте команді `istioctl manifest generate` також усі додаткові прапорці й перевизначення значень, які ви зазвичай використовуєте під час встановлення.
{{< /tip >}}

{{< warning >}}
Якщо ви встановлюєте Istio та керуєте ним за допомогою `istioctl manifest generate`, врахуйте такі застереження:

1. Простір імен Istio (стандартно `istio-system`) повинен бути створений вручну.

1. Стандартно перевірка Istio не буде увімкнена. На відміну від `istioctl install`, команда `manifest generate` не створить конфігурацію вебхука валідації `istiod-default-validator`, якщо не встановлено `values.defaultRevision`:

    {{< text syntax=bash snip_id=none >}}
    $ istioctl manifest generate --set values.defaultRevision=default
    {{< /text >}}

1. Ресурси можуть встановлюватися не в тій послідовності залежностей, що й під час `istioctl install`.

1. Цей метод не тестується як частина випусків Istio.

1. `istioctl install` автоматично виявляє налаштування середовища з контексту Kubernetes. `manifest generate` цього не робить, оскільки працює офлайн, що може призвести до неочікуваних результатів. Зокрема, якщо ваше середовище Kubernetes не підтримує сторонні токени облікових записів служб, виконайте [ці кроки](/docs/ops/best-practices/security/#configure-third-party-service-account-tokens). Рекомендується додати до команди `istio manifest generate` прапорець `--cluster-specific`, щоб визначити середовище цільового кластера та включити відповідні налаштування до згенерованих маніфестів. Для цього потрібен мережевий доступ до запущеного кластера.

1. Під час застосування згенерованого маніфесту командою `kubectl apply` можуть виникати тимчасові помилки, якщо ресурси ще не стали доступні в кластері в потрібній послідовності.

1. `istioctl install` автоматично видаляє ресурси, які більше не потрібні після зміни конфігурації, наприклад після видалення шлюзу. Під час використання `istio manifest generate` з `kubectl` цього не відбувається, тому такі ресурси потрібно видаляти вручну.

{{< /warning >}}
