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
#          docs/setup/install/multicluster/primary-remote_multi-network/index.md
####################################################################################################

snip_set_the_default_network_for_cluster1_1() {
kubectl --context="${CTX_CLUSTER1}" get namespace istio-system && \
  kubectl --context="${CTX_CLUSTER1}" label namespace istio-system topology.istio.io/network=network1
}

snip_configure_cluster1_as_a_primary_1() {
cat <<EOF > cluster1.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    global:
      meshID: mesh1
      multiCluster:
        clusterName: cluster1
      network: network1
      externalIstiod: true
EOF
}

snip_configure_cluster1_as_a_primary_2() {
istioctl install --context="${CTX_CLUSTER1}" -f cluster1.yaml
}

snip_configure_cluster1_as_a_primary_3() {
helm install istio-base istio/base -n istio-system --kube-context "${CTX_CLUSTER1}"
}

snip_configure_cluster1_as_a_primary_4() {
helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER1}" --set global.meshID=mesh1 --set global.externalIstiod=true --set global.multiCluster.clusterName=cluster1 --set global.network=network1
}

snip_install_eastwest_gateway_iop_cluster1() {
samples/multicluster/gen-eastwest-gateway.sh \
    --network network1 | \
    istioctl --context="${CTX_CLUSTER1}" install -y -f -
}

snip_wait_eastwest_gateway_iop_cluster1() {
kubectl --context="${CTX_CLUSTER1}" get svc istio-eastwestgateway -n istio-system
}

! IFS=$'\n' read -r -d '' snip_wait_eastwest_gateway_iop_cluster1_out <<\ENDSNIP
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
ENDSNIP

snip_install_eastwest_gateway_helm_cluster1() {
helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER1}" --set name=istio-eastwestgateway --set networkGateway=network1
}

snip_wait_eastwest_gateway_helm_cluster1() {
kubectl --context="${CTX_CLUSTER1}" get svc istio-eastwestgateway -n istio-system
}

! IFS=$'\n' read -r -d '' snip_wait_eastwest_gateway_helm_cluster1_out <<\ENDSNIP
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
ENDSNIP

snip_install_gateway_api_crds_cluster1() {
kubectl get crd gateways.gateway.networking.k8s.io --context="${CTX_CLUSTER1}" &> /dev/null || \
  { kubectl kustomize "github.com/kubernetes-sigs/gateway-api/config/crd?ref=v1.7.0" | kubectl apply -f - --context="${CTX_CLUSTER1}"; }
}

snip_install_eastwest_gateway_gtwapi_cluster1() {
kubectl apply --context="${CTX_CLUSTER1}" -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: eastwestgateway
  namespace: istio-system
  labels:
    topology.istio.io/network: network1
spec:
  gatewayClassName: istio
  listeners:
  - name: tls-passthrough
    hostname: "*.local"
    port: 15443
    protocol: TLS
    tls:
      mode: Passthrough
      options:
        gateway.istio.io/listener-protocol: auto-passthrough
  - name: tls-istiod
    port: 15012
    protocol: TLS
    tls:
      mode: Passthrough
  - name: tls-istiodwebhook
    port: 15017
    protocol: TLS
    tls:
      mode: Passthrough
EOF
}

snip_wait_eastwest_gateway_gtwapi_cluster1() {
kubectl --context="${CTX_CLUSTER1}" get svc eastwestgateway-istio -n istio-system
}

! IFS=$'\n' read -r -d '' snip_wait_eastwest_gateway_gtwapi_cluster1_out <<\ENDSNIP
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
eastwestgateway-istio   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
ENDSNIP

snip_expose_istiod_iop() {
kubectl apply --context="${CTX_CLUSTER1}" -n istio-system -f \
    samples/multicluster/expose-istiod.yaml
}

snip_expose_istiod_helm() {
kubectl apply --context="${CTX_CLUSTER1}" -n istio-system -f \
    samples/multicluster/expose-istiod.yaml
}

snip_expose_istiod_gtwapi() {
kubectl apply --context="${CTX_CLUSTER1}" -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: TLSRoute
metadata:
  name: istiod-xds
  namespace: istio-system
spec:
  hostnames:
  - istiod.istio-system.svc
  parentRefs:
  - name: eastwestgateway
    sectionName: tls-istiod
  rules:
  - backendRefs:
    - name: istiod
      port: 15012
---
apiVersion: gateway.networking.k8s.io/v1
kind: TLSRoute
metadata:
  name: istiod-webhook
  namespace: istio-system
spec:
  hostnames:
  - istiod.istio-system.svc
  parentRefs:
  - name: eastwestgateway
    sectionName: tls-istiodwebhook
  rules:
  - backendRefs:
    - name: istiod
      port: 443
EOF
}

snip_set_the_control_plane_cluster_for_cluster2_1() {
kubectl --context="${CTX_CLUSTER2}" create namespace istio-system
kubectl --context="${CTX_CLUSTER2}" annotate namespace istio-system topology.istio.io/controlPlaneClusters=cluster1
}

snip_set_the_default_network_for_cluster2_1() {
kubectl --context="${CTX_CLUSTER2}" label namespace istio-system topology.istio.io/network=network2
}

snip_discovery_address_iop() {
export DISCOVERY_ADDRESS=$(kubectl \
    --context="${CTX_CLUSTER1}" \
    -n istio-system get svc istio-eastwestgateway \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
}

snip_discovery_address_helm() {
export DISCOVERY_ADDRESS=$(kubectl \
    --context="${CTX_CLUSTER1}" \
    -n istio-system get svc istio-eastwestgateway \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
}

snip_discovery_address_gtwapi() {
export DISCOVERY_ADDRESS=$(kubectl \
    --context="${CTX_CLUSTER1}" \
    -n istio-system get svc eastwestgateway-istio \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
}

snip_configure_cluster2_as_a_remote_4() {
cat <<EOF > cluster2.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  profile: remote
  values:
    istiodRemote:
      injectionPath: /inject/cluster/cluster2/net/network2
    global:
      remotePilotAddress: ${DISCOVERY_ADDRESS}
EOF
}

snip_configure_cluster2_as_a_remote_5() {
istioctl install --context="${CTX_CLUSTER2}" -f cluster2.yaml
}

snip_configure_cluster2_as_a_remote_6() {
helm install istio-base istio/base -n istio-system --set profile=remote --kube-context "${CTX_CLUSTER2}"
}

snip_configure_cluster2_as_a_remote_7() {
helm install istiod istio/istiod -n istio-system --set profile=remote --set global.multiCluster.clusterName=cluster2 --set global.network=network2 --set istiodRemote.injectionPath=/inject/cluster/cluster2/net/network2 --set global.remotePilotAddress="${DISCOVERY_ADDRESS}" --kube-context "${CTX_CLUSTER2}"
}

snip_attach_cluster2_as_a_remote_cluster_of_cluster1_1() {
istioctl create-remote-secret \
    --context="${CTX_CLUSTER2}" \
    --name=cluster2 | \
    kubectl apply -f - --context="${CTX_CLUSTER1}"
}

snip_install_eastwest_gateway_iop_cluster2() {
samples/multicluster/gen-eastwest-gateway.sh \
    --network network2 | \
    istioctl --context="${CTX_CLUSTER2}" install -y -f -
}

snip_wait_eastwest_gateway_iop_cluster2() {
kubectl --context="${CTX_CLUSTER2}" get svc istio-eastwestgateway -n istio-system
}

! IFS=$'\n' read -r -d '' snip_wait_eastwest_gateway_iop_cluster2_out <<\ENDSNIP
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
ENDSNIP

snip_install_eastwest_gateway_helm_cluster2() {
helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER2}" --set name=istio-eastwestgateway --set networkGateway=network2
}

snip_wait_eastwest_gateway_helm_cluster2() {
kubectl --context="${CTX_CLUSTER2}" get svc istio-eastwestgateway -n istio-system
}

! IFS=$'\n' read -r -d '' snip_wait_eastwest_gateway_helm_cluster2_out <<\ENDSNIP
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
ENDSNIP

snip_install_eastwest_gateway_gtwapi_cluster2() {
helm install eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER2}" --set name=eastwestgateway-istio --set networkGateway=network2
}

snip_wait_eastwest_gateway_gtwapi_cluster2() {
kubectl --context="${CTX_CLUSTER2}" get svc eastwestgateway-istio -n istio-system
}

! IFS=$'\n' read -r -d '' snip_wait_eastwest_gateway_gtwapi_cluster2_out <<\ENDSNIP
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
eastwestgateway-istio   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
ENDSNIP

snip_expose_services_iop() {
kubectl --context="${CTX_CLUSTER1}" apply -n istio-system -f \
    samples/multicluster/expose-services.yaml
}

snip_expose_services_helm() {
kubectl --context="${CTX_CLUSTER1}" apply -n istio-system -f \
    samples/multicluster/expose-services.yaml
}

snip_delete_eastwest_gateways_gtwapi() {
kubectl delete tlsroute istiod-xds istiod-webhook -n istio-system --context="${CTX_CLUSTER1}"
kubectl delete gtw --cascade=foreground eastwestgateway -n istio-system --context="${CTX_CLUSTER1}"
helm delete eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER2}"
}

snip_cleanup_helm_cluster1() {
helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER1}"
helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER1}"
helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER1}"
}

snip_delete_istio_system_cluster1() {
kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
}

snip_cleanup_helm_cluster2() {
helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER2}"
helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER2}"
helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER2}"
}

snip_delete_istio_system_cluster2() {
kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
}

snip_delete_crds() {
kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
kubectl get crd -oname --context "${CTX_CLUSTER2}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER2}"
}

snip_delete_gateway_api_crds() {
kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'gateway.networking.k8s.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
}
