---
title: Токени JWT
description: Показує, як налаштувати контроль доступу для токена JWT.
weight: 30
keywords: [security,authorization,jwt,claim]
aliases:
    - /uk/docs/tasks/security/rbac-groups/
    - /uk/docs/tasks/security/authorization/rbac-groups/
owner: istio/wg-security-maintainers
test: yes
---

Це завдання показує, як налаштувати політику авторизації Istio для забезпечення доступу на основі JSON Web Token (JWT). Політика авторизації Istio підтримує заявки JWT типу «рядок», списки рядків і рядки зі значеннями, розділеними пробілами.

## Перед початком {#before-you-begin}

Перед тим, як почати це завдання, виконайте наступне:

* Завершіть [завдання автентифікації кінцевого користувача в Istio](/docs/tasks/security/authentication/authn-policy/#end-user-authentication).

* Прочитайте [концепції авторизації в Istio](/docs/concepts/security/#authorization).

* Встановіть Istio за допомогою [інструкції з встановлення Istio](/docs/setup/install/istioctl/).

* Розгорніть два навантаження: `httpbin` та `curl`. Розгорніть їх в одному просторі імен, наприклад, `foo`. Обидва навантаження працюють з проксі Envoy перед кожним. Розгорніть простір імен та навантаження за допомогою цих команд:

    {{< text bash >}}
    $ kubectl create ns foo
    $ kubectl apply -f <(istioctl kube-inject -f @samples/httpbin/httpbin.yaml@) -n foo
    $ kubectl apply -f <(istioctl kube-inject -f @samples/curl/curl.yaml@) -n foo
    {{< /text >}}

* Переконайтесь, що `curl` успішно спілкується з `httpbin`, використовуючи цю команду:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl http://httpbin.foo:8000/ip -sS -o /dev/null -w "%{http_code}\n"
    200
    {{< /text >}}

{{< warning >}}
Якщо ви не бачите очікуваного результату, спробуйте ще раз через кілька секунд. Кешування та розповсюдження можуть викликати затримку.
{{< /warning >}}

## Дозвіл запитів з дійсним JWT та заявками у вигляді списків{#allow-requests-with-valid-jwt-and-list-typed-claims}

1. Наступна команда створює політику автентифікації запитів `jwt-example` для навантаження `httpbin` у просторі імен `foo`. Ця політика для навантаження `httpbin` приймає JWT, виданий `testing@secure.istio.io`:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: RequestAuthentication
    metadata:
      name: "jwt-example"
      namespace: foo
    spec:
      selector:
        matchLabels:
          app: httpbin
      jwtRules:
      - issuer: "testing@secure.istio.io"
        jwksUri: "{{< github_file >}}/security/tools/jwt/samples/jwks.json"
    EOF
    {{< /text >}}

1. Перевірте, що запит з недійсним JWT відхилено:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -H "Authorization: Bearer invalidToken" -w "%{http_code}\n"
    401
    {{< /text >}}

1. Перевірте, що запит без JWT дозволено, оскільки політики авторизації немає:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -w "%{http_code}\n"
    200
    {{< /text >}}

1. Наступна команда створює політику авторизації `require-jwt` для навантаження `httpbin` у просторі імен `foo`. Політика вимагає, щоб усі запити до навантаження `httpbin` мали дійсний JWT з `requestPrincipal`, встановленим на `testing@secure.istio.io/testing@secure.istio.io`. Istio створює атрибут `requestPrincipal`, обʼєднуючи значення `iss` та `sub` токена JWT через роздільник `/`, як показано:

    {{< text syntax="bash" expandlinks="false" >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: AuthorizationPolicy
    metadata:
      name: require-jwt
      namespace: foo
    spec:
      selector:
        matchLabels:
          app: httpbin
      action: ALLOW
      rules:
      - from:
        - source:
           requestPrincipals: ["testing@secure.istio.io/testing@secure.istio.io"]
    EOF
    {{< /text >}}

1. Отримайте JWT, що встановлює ключі `iss` і `sub` до однакового значення `testing@secure.istio.io`. Це дозволяє Istio згенерувати атрибут `requestPrincipal` зі значенням `testing@secure.istio.io/testing@secure.istio.io`:

    {{< text syntax="bash" expandlinks="false" >}}
    $ TOKEN=$(curl {{< github_file >}}/security/tools/jwt/samples/demo.jwt -s) && echo "$TOKEN" | cut -d '.' -f2 - | base64 --decode
    {"exp":4685989700,"foo":"bar","iat":1532389700,"iss":"testing@secure.istio.io","sub":"testing@secure.istio.io"}
    {{< /text >}}

1. Перевірте, що запит з дійсним JWT дозволено:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -H "Authorization: Bearer $TOKEN" -w "%{http_code}\n"
    200
    {{< /text >}}

1. Перевірте, що запит без JWT відхилено:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -w "%{http_code}\n"
    403
    {{< /text >}}

1. Наступна команда оновлює політику авторизації `require-jwt`, щоб також вимагати
   щоб JWT мав заявку на імʼя `groups`, що містить значення `group1`:

    {{< text syntax="bash" expandlinks="false" >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: AuthorizationPolicy
    metadata:
      name: require-jwt
      namespace: foo
    spec:
      selector:
        matchLabels:
          app: httpbin
      action: ALLOW
      rules:
      - from:
        - source:
           requestPrincipals: ["testing@secure.istio.io/testing@secure.istio.io"]
        when:
        - key: request.auth.claims[groups]
          values: ["group1"]
    EOF
    {{< /text >}}

    {{< warning >}}
    Не включайте лапки в поле `request.auth.claims`, якщо сам claim не містить лапок.
    {{< /warning >}}

1. Отримайте JWT, що додає заявку `groups` у список рядків: `group1` та `group2`:

    {{< text syntax="bash" expandlinks="false" >}}
    $ TOKEN_GROUP=$(curl {{< github_file >}}/security/tools/jwt/samples/groups-scope.jwt -s) && echo "$TOKEN_GROUP" | cut -d '.' -f2 - | base64 --decode
    {"exp":3537391104,"groups":["group1","group2"],"iat":1537391104,"iss":"testing@secure.istio.io","scope":["scope1","scope2"],"sub":"testing@secure.istio.io"}
    {{< /text >}}

1. Перевірте, що запит з JWT, який містить `group1` у заявці `groups`, дозволено:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -H "Authorization: Bearer $TOKEN_GROUP" -w "%{http_code}\n"
    200
    {{< /text >}}

1. Переконайтеся, що запит з JWT, який не має заявки `groups`, відхилено:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -H "Authorization: Bearer $TOKEN" -w "%{http_code}\n"
    403
    {{< /text >}}

## Дозвіл запитів з дійсним JWT і заявками, розділеними пробілами {#allow-requests-with-valid-jwt-and-space-delimited-claims}

Деякі заявки JWT кодують кілька значень як один рядок, розділений пробілами, а не як масив JSON. Відомий приклад — заявка OAuth2 `scope`, яку [RFC 6749](https://datatracker.ietf.org/doc/html/rfc6749#section-3.3) визначає як список значень, розділених пробілами.

Istio завжди обробляє заявки `scope` і `permission` як розділені пробілами та розбиває їх на окремі значення, з якими можуть зіставлятися політики авторизації. Щоб так само обробляти інші власні заявки, явно додайте їх до поля `spaceDelimitedClaims` у `JWTRule`. Без цього поля значення власної заявки на кшталт `"admin editor"` зіставляється як один точний рядок.

{{< text json >}}
{"iss": "testing@secure.istio.io", "roles": "admin editor"}
{{< /text >}}

1. Завантажте скрипт для створення JWT і ключ підпису:

    {{< text bash >}}
    $ wget --no-verbose {{< github_file >}}/security/tools/jwt/samples/gen-jwt.py
    $ wget --no-verbose {{< github_file >}}/security/tools/jwt/samples/key.pem
    {{< /text >}}

    {{< tip >}}
    Якщо бібліотеку [jwcrypto](https://pypi.org/project/jwcrypto) ще не встановлено у вашій системі, завантажте її.
    {{< /tip >}}

1. Наведена нижче команда оновлює політику автентифікації запитів `jwt-example`, указуючи, що заявка `roles` розділена пробілами:

    {{< text syntax="bash" expandlinks="false" >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: RequestAuthentication
    metadata:
      name: "jwt-example"
      namespace: foo
    spec:
      selector:
        matchLabels:
          app: httpbin
      jwtRules:
      - issuer: "testing@secure.istio.io"
        jwksUri: "{{< github_file >}}/security/tools/jwt/samples/jwks.json"
        spaceDelimitedClaims: ["roles"]
    EOF
    {{< /text >}}

    {{< warning >}}
    Без `spaceDelimitedClaims` значення на кшталт `"admin editor"` обробляється як один непрозорий рядок. Політика авторизації, яка вимагає `admin`, не зіставить його, тому запити буде відхилено, навіть якщо токен містить потрібне значення.
    {{< /warning >}}

1. Наведена нижче команда оновлює політику авторизації `require-jwt`, вимагаючи, щоб заявка `roles` містила значення `admin`:

    {{< text syntax="bash" expandlinks="false" >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: AuthorizationPolicy
    metadata:
      name: require-jwt
      namespace: foo
    spec:
      selector:
        matchLabels:
          app: httpbin
      action: ALLOW
      rules:
      - from:
        - source:
           requestPrincipals: ["testing@secure.istio.io/testing@secure.istio.io"]
        when:
        - key: request.auth.claims[roles]
          values: ["admin"]
    EOF
    {{< /text >}}

1. Отримайте JWT зі значенням `"admin editor"` у заявці `roles`:

    {{< text bash >}}
    $ TOKEN_ROLES=$(python3 ./gen-jwt.py ./key.pem --claims "roles:admin editor")
    {{< /text >}}

1. Переконайтеся, що запит із цим JWT дозволено, оскільки заявка `roles`, розділена пробілами, містить `admin`:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -H "Authorization: Bearer $TOKEN_ROLES" -w "%{http_code}\n"
    200
    {{< /text >}}

1. Отримайте JWT, заявка `roles` якого не містить `admin`:

    {{< text bash >}}
    $ TOKEN_NO_ADMIN=$(python3 ./gen-jwt.py ./key.pem --claims "roles:editor")
    {{< /text >}}

1. Переконайтеся, що запит відхилено:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -n foo -o jsonpath={.items..metadata.name})" -c curl -n foo -- curl "http://httpbin.foo:8000/headers" -sS -o /dev/null -H "Authorization: Bearer $TOKEN_NO_ADMIN" -w "%{http_code}\n"
    403
    {{< /text >}}

## Очищення {#clean-up}

Видалити простір імен `foo`:

{{< text bash >}}
$ kubectl delete namespace foo
{{< /text >}}

Якщо ви завантажили `gen-jwt.py` і `key.pem` для розділу про заявки, розділені пробілами, видаліть їх:

{{< text bash >}}
$ rm -f ./gen-jwt.py ./key.pem
{{< /text >}}
