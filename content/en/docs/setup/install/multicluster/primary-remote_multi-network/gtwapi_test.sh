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

# @setup multicluster

set -e
set -u
set -o pipefail

source content/en/docs/setup/install/multicluster/common.sh
set_multi_network_vars

function install_istio_on_cluster1_gtwapi {
    echo "Installing Istio on Primary cluster: ${CTX_CLUSTER1}"
    snip_configure_cluster1_as_a_primary_1
    echo y | snip_configure_cluster1_as_a_primary_2

    echo "Creating the east-west gateway"
    snip_install_eastwest_gateway_iop_cluster1

    echo "Waiting for the east-west gateway to have an external IP"
    _verify_like snip_wait_eastwest_gateway_cluster1 "$snip_wait_eastwest_gateway_cluster1_out"

    # The Gateway API CRDs are only needed in the cluster running the control
    # plane, because that is the only cluster whose Gateway API resources istiod
    # reads.
    echo "Installing the Gateway API CRDs"
    snip_install_gateway_api_crds_cluster1

    echo "Exposing istiod via the east-west gateway"
    snip_expose_istiod_gtwapi
}

function install_istio_on_cluster2_gtwapi {
    echo "Installing Istio on Remote cluster: ${CTX_CLUSTER2}"
    snip_set_control_plane_cluster_for_cluster2
    snip_set_default_network_for_cluster2
    snip_get_discovery_address
    snip_create_cluster2_istio_operator_config
    echo y | snip_install_istioctl_cluster2

    echo "Enabling API server access to remote cluster"
    snip_attach_cluster2_as_remote_cluster

    echo "Creating the east-west gateway"
    snip_install_eastwest_gateway_iop_cluster2

    echo "Waiting for the east-west gateway to have an external IP"
    _verify_like snip_wait_eastwest_gateway_cluster2 "$snip_wait_eastwest_gateway_cluster2_out"
}

time install_istio_on_cluster1_gtwapi
time install_istio_on_cluster2_gtwapi

# The auto-passthrough listener of the Gateway applied to cluster1 already
# exposes user services on the east-west gateways of both clusters, so the
# "Expose services in cluster1 and cluster2" step is intentionally skipped here.

time verify_load_balancing

# @cleanup
source content/en/docs/setup/install/multicluster/common.sh
set_multi_network_vars
time cleanup_istioctl
time snip_delete_gateway_api_crds

# Everything should be removed once cleanup completes. Use a small
# timeout for comparing cluster snapshots before/after the test.
export VERIFY_TIMEOUT=20
