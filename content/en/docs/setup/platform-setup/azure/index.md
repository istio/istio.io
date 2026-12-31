---
title: Azure
description: Instructions to set up an Azure cluster for Istio.
weight: 10
skip_seealso: true
aliases:
  - /docs/setup/kubernetes/prepare/platform-setup/azure/
  - /docs/setup/kubernetes/platform-setup/azure/
keywords: [platform-setup, azure]
owner: istio/wg-environments-maintainers
test: no
---

Follow these instructions to prepare an Azure cluster for Istio.

{{< tip >}}
Azure offers a {{< gloss >}}managed control plane{{< /gloss >}} add-on for the Azure Kubernetes Service (AKS),
which you can use instead of installing Istio manually.
Please refer to [Deploy Istio-based service mesh add-on for Azure Kubernetes Service](https://learn.microsoft.com/azure/aks/istio-deploy-addon)
for details and instructions.
{{< /tip >}}

You can deploy a Kubernetes cluster to Azure with [AKS](https://azure.microsoft.com/services/kubernetes-service/) or [Cluster API provider for Azure (CAPZ) for self-managed Kubernetes or AKS](https://capz.sigs.k8s.io/), which supports Istio.

## AKS

You can create an AKS cluster with [the Azure CLI](https://learn.microsoft.com/azure/aks/learn/quick-kubernetes-deploy-cli), [the Azure portal](https://learn.microsoft.com/azure/aks/learn/quick-kubernetes-deploy-portal), [Bicep](https://learn.microsoft.com/azure/aks/learn/quick-kubernetes-deploy-bicep?tabs=azure-cli), or [Terraform](https://learn.microsoft.com/azure/aks/learn/quick-kubernetes-deploy-terraform?tabs=bash). You can also use [AKS Automatic](https://learn.microsoft.com/azure/aks/intro-aks-automatic) for preconfigured defaults, including Azure CNI Overlay powered by Cilium and managed Gateway API CRDs (AKS 1.36+).

For the Azure CLI option, complete `az login` authentication or use Azure Cloud Shell, then run the following commands.

1. Determine a region name that supports AKS:

    {{< text bash >}}
    $ az provider list --query "[?namespace=='Microsoft.ContainerService'].resourceTypes[] | [?resourceType=='managedClusters'].locations[]" -o tsv
    {{< /text >}}

1. Verify the supported Kubernetes versions for the region:

    Replace `<location>` with a region value from the previous step, then run:

    {{< text bash >}}
    $ az aks get-versions --location "<location>" --output table
    {{< /text >}}

    Choose a version within Istio's [supported Kubernetes versions](/docs/releases/supported-releases/#support-status-of-istio-releases) ({{< supported_kubernetes_versions >}}).

1. Create the resource group and deploy the AKS cluster:

    Replace `myResourceGroup`, `myAKSCluster`, `<location>`, and `<kubernetes-version>` with your chosen values, then run:

    {{< text bash >}}
    $ az group create --name myResourceGroup --location "<location>"
    $ az aks create --resource-group myResourceGroup --name myAKSCluster --node-count 3 --kubernetes-version "<kubernetes-version>" --network-plugin azure --network-plugin-mode overlay
    {{< /text >}}

    To deploy an [AKS Automatic](https://learn.microsoft.com/azure/aks/intro-aks-automatic) cluster instead (with Azure CNI Overlay powered by Cilium and managed Gateway API CRDs preconfigured on AKS 1.36+), run:

    {{< text bash >}}
    $ az aks create --resource-group myResourceGroup --name myAKSCluster --sku automatic
    {{< /text >}}

    {{< warning >}}
    **AKS Deployment Safeguards and admission policies:** Clusters with [AKS Deployment Safeguards](https://learn.microsoft.com/azure/aks/deployment-safeguards) enabled in `Enforce` mode (locked to `Enforce` on AKS Automatic, and optional on AKS Standard) block the privileged host access or elevated capabilities required by Istio across both sidecar mode (`istio-init` and `istio-cni`) and ambient mode (`ztunnel` and `istio-cni`). Before installing Istio, exclude `istio-system` (and any sidecar-injected application namespaces when using `istio-init` instead of `istio-cni`) with `az aks safeguards update --resource-group myResourceGroup --name myAKSCluster --level Enforce --excluded-ns istio-system`. On AKS Standard clusters, you can alternatively set Deployment Safeguards to `Warn` mode. On AKS Automatic, excluding `istio-system` from Deployment Safeguards alone is not sufficient for the default upstream `istio-cni` and `ztunnel` Helm charts because AKS Automatic also [blocks reserved and broad wildcard tolerations](https://learn.microsoft.com/azure/aks/automatic/aks-automatic-managed-system-node-pools-about#security-restrictions-for-managed-system-node-pools) cluster-wide, with no namespace exclusions. The admission error names the `aks-managed-critical-addons-only` policy. Override the default `tolerations` on both charts as shown in [Setting tolerations on AKS Automatic](#setting-tolerations-on-aks-automatic).
    {{< /warning >}}

    {{< tip >}}
    To use [Azure CNI Powered by Cilium](https://learn.microsoft.com/azure/aks/azure-cni-powered-by-cilium) on a Standard cluster, add `--network-dataplane cilium` to the `az aks create` command.
    {{< /tip >}}

1. Get the AKS `kubeconfig` credentials:

    Replace `myResourceGroup` and `myAKSCluster` with the names from the previous step and run:

    {{< text bash >}}
    $ az aks get-credentials --resource-group myResourceGroup --name myAKSCluster
    {{< /text >}}

### Using ambient mode on AKS

When installing Istio in ambient mode (`ztunnel` and `istio-cni`) on AKS, account for the following platform requirements:

- **Networking and Cilium:** Azure CNI Overlay is supported for ambient mode. When using Azure CNI Powered by Cilium (including on AKS Automatic), review the [Cilium platform prerequisites](/docs/ambient/install/platform-prerequisites/#cilium).
- **Linux nodes and virtual nodes:** Both `ztunnel` and `istio-cni` run only on Linux nodes. Their default charts only set `nodeSelector` (`kubernetes.io/os: linux`) and tolerate `NoSchedule` and `NoExecute` taints by default. If your cluster uses AKS virtual nodes (`virtual-kubelet`), configure custom `nodeAffinity` on both charts to exclude `type=virtual-kubelet` nodes.
- **Deployment Safeguards and admission policies:** Exclude `istio-system` from AKS Deployment Safeguards (or set Deployment Safeguards to `Warn` mode on AKS Standard clusters) as described in the Deployment Safeguards note under [AKS](#aks) above. On AKS Automatic, also [override the default `tolerations`](#setting-tolerations-on-aks-automatic) on the upstream `istio-cni` and `ztunnel` Helm charts.

### Setting tolerations on AKS Automatic

By default, the `istio/cni` and `istio/ztunnel` charts tolerate `CriticalAddonsOnly`, and tolerate all `NoSchedule` and `NoExecute` taints without setting a `key`. AKS Automatic rejects both. To override these defaults, save the following values as `aks-automatic-values.yaml`, with one entry for each custom taint on your node pools:

{{< text yaml >}}
tolerations:
- key: <taint-key>
  operator: Exists
  effect: NoSchedule
{{< /text >}}

If your node pools have no custom taints, set `tolerations: []` instead. Kubernetes [automatically adds tolerations](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/#taints-and-tolerations) for node conditions, such as `node.kubernetes.io/disk-pressure`, to `DaemonSet` pods.

Both charts read the same top-level `tolerations` value, so add `-f aks-automatic-values.yaml` to the `helm install` command for each chart.

### Using Gateway API with Azure

If you are using Gateway API with AKS, add the following configuration to the `Gateway` resource:

{{< text yaml >}}
infrastructure:
  annotations:
    service.beta.kubernetes.io/port_<http[s] port>_health-probe_protocol: tcp
{{< /text >}}

where `<http[s] port>` is the port number of your HTTP or HTTPS listener.
If you have multiple HTTP or HTTPS listeners, add an annotation for each listener.
This annotation is required for Azure Load Balancer health probes to succeed when the `/` path does not return HTTP `200`, and applies to both `istio` and `istio-agentgateway` `GatewayClass` resources.

For example, if you are following the [Ingress Gateways](/docs/tasks/traffic-management/ingress/ingress-control/) task using Gateway API, deploy the following `Gateway` instead:

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: httpbin-gateway
spec:
  infrastructure:
    annotations:
      service.beta.kubernetes.io/port_80_health-probe_protocol: tcp
  gatewayClassName: istio
  listeners:
  - name: http
    hostname: "httpbin.example.com"
    port: 80
    protocol: HTTP
    allowedRoutes:
      namespaces:
        from: Same
EOF
{{< /text >}}
