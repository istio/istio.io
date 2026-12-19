#!/bin/bash
# shellcheck disable=SC2034,SC2153,SC2155,SC2164

# Copyright Istio Authors. All Rights Reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

####################################################################################################
# WARNING: THIS IS AN AUTO-GENERATED FILE, DO NOT EDIT. PLEASE MODIFY THE ORIGINAL MARKDOWN FILE:
#          docs/tasks/security/tls-configuration/post-quantum/index.md
####################################################################################################

snip_install_sidecar() {
istioctl install --set values.pilot.env.COMPLIANCE_POLICY=pqc -y
}

snip_install_ambient() {
istioctl install --set profile=ambient --set values.pilot.env.COMPLIANCE_POLICY=pqc --set values.ztunnel.env.COMPLIANCE_POLICY=pqc -y
}

snip_label_sidecar() {
kubectl create namespace foo
kubectl label namespace foo istio-injection=enabled
}

snip_label_ambient() {
kubectl create namespace foo
kubectl label namespace foo istio.io/dataplane-mode=ambient
}

snip_deploy_samples() {
kubectl apply -n foo -f samples/httpbin/httpbin.yaml
kubectl apply -n foo -f samples/curl/curl.yaml
}

snip_deploy_probe() {
kubectl create namespace probe
kubectl apply -n probe -f samples/curl/curl.yaml
}

snip_mesh_request() {
kubectl exec -n foo deploy/curl -- curl -s -o /dev/null -w "%{http_code}\n" http://httpbin.foo:8000/get
}

! IFS=$'\n' read -r -d '' snip_mesh_request_out <<\ENDSNIP
200
ENDSNIP

snip_istiod_pqc() {
kubectl exec -n probe deploy/curl -- curl -sk -o /dev/null -w "%{http_code}\n" --curves X25519MLKEM768 https://istiod.istio-system:15012/
}

! IFS=$'\n' read -r -d '' snip_istiod_pqc_out <<\ENDSNIP
415
ENDSNIP

snip_istiod_classical() {
kubectl exec -n probe deploy/curl -- curl -sSk -o /dev/null --curves P-256 https://istiod.istio-system:15012/
}

! IFS=$'\n' read -r -d '' snip_istiod_classical_out <<\ENDSNIP
curl: (35) TLS connect error: error:0A000410:SSL routines::ssl/tls alert handshake failure
command terminated with exit code 35
ENDSNIP

snip_sidecar_config() {
istioctl proxy-config cluster deploy/curl -n foo --fqdn httpbin.foo.svc.cluster.local -o json | grep -A2 -E '"(ecdhCurves|tlsMinimumProtocolVersion)"'
}

! IFS=$'\n' read -r -d '' snip_sidecar_config_out <<\ENDSNIP
                            "tlsMinimumProtocolVersion": "TLSv1_3",
                            "tlsMaximumProtocolVersion": "TLSv1_3",
                            "cipherSuites": [
--
                            "ecdhCurves": [
                                "X25519MLKEM768"
                            ]
ENDSNIP

snip_sidecar_enable_stats() {
kubectl patch deployment httpbin -n foo --type merge -p '{"spec":{"template":{"metadata":{"annotations":{"proxy.istio.io/config":"proxyStatsMatcher:\n  inclusionRegexps:\n  - \".*ssl.*\"\n"}}}}}'
kubectl rollout status deployment httpbin -n foo
}

snip_sidecar_stats() {
kubectl exec -n foo deploy/curl -- curl -s -o /dev/null http://httpbin.foo:8000/get
kubectl exec -n foo deploy/httpbin -c istio-proxy -- pilot-agent request GET stats | grep -E 'ssl\.(curves|versions)\.' | grep -v ': 0$'
}

! IFS=$'\n' read -r -d '' snip_sidecar_stats_out <<\ENDSNIP
listener.0.0.0.0_15006.ssl.curves.X25519MLKEM768: 1
listener.0.0.0.0_15006.ssl.versions.TLSv1.3: 1
ENDSNIP

snip_ambient_pod_ip() {
export HTTPBIN_IP=$(kubectl get pod -n foo -l app=httpbin -o jsonpath='{.items[0].status.podIP}')
}

snip_ambient_pqc() {
kubectl exec -n probe deploy/curl -- curl -sSk -o /dev/null --curves X25519MLKEM768 "https://${HTTPBIN_IP}:15008/"
}

! IFS=$'\n' read -r -d '' snip_ambient_pqc_out <<\ENDSNIP
curl: (56) OpenSSL SSL_read: OpenSSL/3.5.2: error:0A00045C:SSL routines::tlsv13 alert certificate required, errno 0
command terminated with exit code 56
ENDSNIP

snip_ambient_classical() {
kubectl exec -n probe deploy/curl -- curl -sSk -o /dev/null --curves P-256 "https://${HTTPBIN_IP}:15008/"
}

! IFS=$'\n' read -r -d '' snip_ambient_classical_out <<\ENDSNIP
curl: (35) TLS connect error: error:0A000410:SSL routines::ssl/tls alert handshake failure
command terminated with exit code 35
ENDSNIP

snip_cleanup_namespaces() {
kubectl delete namespace foo probe
}

snip_cleanup_istio() {
istioctl uninstall --purge -y
kubectl delete namespace istio-system
}
