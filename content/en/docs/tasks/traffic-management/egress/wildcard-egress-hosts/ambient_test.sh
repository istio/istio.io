#!/usr/bin/env bash
# shellcheck disable=SC1090,SC2154,SC2155

# Copyright 2026 Istio Authors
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

source "tests/util/gateway-api.sh"

# @setup profile=none

set -e
set -u
set -o pipefail

_skip_if_kind_ipv6 "test connects to wikipedia.org via wildcard egress"

snip_dynamic_dns_ambient_install
_wait_for_deployment istio-system istiod
_wait_for_daemonset istio-system ztunnel
_wait_for_daemonset istio-system istio-cni-node

snip_dynamic_dns_ambient_deploy
_wait_for_deployment default curl

bpsnip_gateway_api_install_crds_install_crds
_verify_contains snip_dynamic_dns_ambient_waypoint "$snip_dynamic_dns_ambient_waypoint_out"
_wait_for_gateway default waypoint

snip_dynamic_dns_ambient_apply
_wait_for_resource serviceentry default wikipedia-dynamic

_verify_same snip_dynamic_dns_ambient_request "$snip_dynamic_dns_ambient_request_out"
_verify_contains snip_dynamic_dns_ambient_check "inbound-vip|443|tcp|*.wikipedia.org"

# @cleanup
snip_dynamic_dns_ambient_cleanup
# wait for the waypoint to be gone before the Gateway API CRDs are removed below
kubectl wait --for=delete deployment/waypoint -n default --timeout=2m
snip_cleanup_1
snip_cleanup_2
kubectl delete ns istio-system
remove_gateway_api_crds
