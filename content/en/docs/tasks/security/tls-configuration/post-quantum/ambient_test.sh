#!/usr/bin/env bash
# shellcheck disable=SC1090,SC2154

# Copyright Istio Authors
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

set -e
set -u
set -o pipefail

# @setup profile=none

snip_install_ambient
_wait_for_deployment istio-system istiod
_wait_for_daemonset istio-system istio-cni-node
_wait_for_daemonset istio-system ztunnel

snip_label_ambient
snip_deploy_samples
snip_deploy_probe
_wait_for_deployment foo httpbin
_wait_for_deployment foo curl
_wait_for_deployment probe curl

_verify_same snip_mesh_request "$snip_mesh_request_out"

# istiod accepts only X25519MLKEM768.
_verify_same snip_istiod_pqc "$snip_istiod_pqc_out"
_verify_contains snip_istiod_classical "handshake failure"

# ztunnel accepts only X25519MLKEM768. With it, the handshake gets as far as asking for a client certificate.
snip_ambient_pod_ip
_verify_contains snip_ambient_pqc "certificate required"
_verify_contains snip_ambient_classical "handshake failure"

# @cleanup
snip_cleanup_namespaces
snip_cleanup_istio
