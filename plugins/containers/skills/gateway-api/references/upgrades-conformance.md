# CRD Channels, Upgrades and Conformance

## Channels
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/versioning.md

- **Standard:** GA resources and fields. **Experimental:** a superset with no compatibility guarantee; fields can disappear in a minor release.
- Use Standard in production. Adopting one experimental field puts the whole cluster's CRDs on that channel.
- Minor releases can loosen validation, change status reasons and change conformance in every channel. Alerts that match on `reason` can break.
- Supported on at least the 5 most recent Kubernetes minors. TLSRoute validation needs Kubernetes 1.31+.
- `monthly-YYYY-MM` tags are experimental-only previews. Never deploy them for stability.

See what is installed:

```bash
kubectl get crd gateways.gateway.networking.k8s.io -o jsonpath='{.metadata.annotations}'
# gateway.networking.k8s.io/bundle-version and gateway.networking.k8s.io/channel
```

## Install and upgrade
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/introduction.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/crd-management/_index.md

```bash
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.1/standard-install.yaml
```

1. Find the CRD owner first. Many controllers install and remove the bundle, and managed clusters may own it. Two owners will fight.
2. Match the version to what **every** Gateway controller in the cluster supports, not just the newest one.
3. Read the release notes and go one minor at a time, the most tested path.
4. Never roll back: data in new fields is lost. Test the upgrade in another cluster instead.
5. Deleting the CRDs deletes all Gateway API objects cluster-wide. Before uninstalling a controller, check whether its chart owns the CRDs.
6. An experimental upgrade may need uninstall and reinstall, which means losing the objects. Export them first.

**Old storage versions.** Clusters that go back before v1.2 may have `v1alpha2` in `status.storedVersions` for `grpcroutes` or `referencegrants`, which blocks the upgrade. Rewrite the stored objects first, then patch:

```bash
kubectl get crd grpcroutes.gateway.networking.k8s.io -o jsonpath='{.status.storedVersions}'
kubectl patch customresourcedefinitions grpcroutes.gateway.networking.k8s.io --subresource='status' --type='merge' \
  -p '{"status":{"storedVersions":["v1"]}}'      # v1beta1 for referencegrants in the v1.2 upgrade
```

Never patch `storedVersions` before rewriting the objects. `kube-storage-version-migrator` can do the rewrite.

The old validating webhook was removed in v1.1; CEL rules in the CRDs replace it. Remove leftovers.

## safe-upgrades admission policy
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/v1.7.1/config/crd/standard/gateway.networking.k8s.io_vap_safeupgrades.yaml ; https://github.com/kubernetes-sigs/gateway-api/blob/v1.7.1/config/crd/experimental/gateway.networking.k8s.io_vap_safeupgrades.yaml ; https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.5-CHANGELOG.md

- From v1.5 the bundle includes a ValidatingAdmissionPolicy, `safe-upgrades.gateway.networking.k8s.io`, with `failurePolicy: Fail` and action `Deny`.
- It blocks experimental CRDs on top of standard ones, and downgrades to old bundles. The floor depends on the installed bundle: v1.5 and v1.6 standard deny bundles older than v1.5.0; v1.7.1 standard denies anything older than v1.7.0; v1.7.1 experimental allows v1.5 and later. After installing v1.7.1 standard you cannot roll the CRDs back to v1.6 while the policy is in place, so test the upgrade first.
- The error tells you to uninstall the policy. Do so only as a planned channel change agreed with the cluster owner, then restore it.
- If a controller's Helm chart fails on this policy, the chart carries older or experimental CRDs. Turn off its CRD install rather than the policy.

## Conformance
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/conformance/_index.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/conformance/levels.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/implementers-guide/_index.md

- **Core:** every implementation. **Extended:** portable but optional. **Implementation-specific:** untested, not portable.
- Conformant means a report for the latest release or the one before, with every claimed profile passing and nothing skipped. "Partially Conformant" is deprecated and goes away in v1.8.
- Profiles: `GATEWAY-HTTP`, `GATEWAY-GRPC`, `GATEWAY-TLS`, `GATEWAY-TCP`, `GATEWAY-UDP`, `MESH-HTTP`, `MESH-GRPC`.
- Reports are self-submitted by each implementation.

```bash
kubectl get gatewayclass example -o jsonpath='{range .status.supportedFeatures[*]}{.name}{"\n"}{end}'
```

## Choosing an implementation
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress-nginx.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/conformance/reports/

1. List the ingress-nginx annotations with no Standard equivalent. Drop any implementation without a policy for them.
2. Check its report for the Extended features you use.
3. Prefer what fits: an existing CNI, mesh or cloud load balancer, or a proxy the team already runs.
4. Check which CRD version it supports against what else is in the cluster.

Reports seen on 2026-12-24 (a snapshot, not a ranking; read the directory for current state):

- **v1.7:** agentgateway, Airlock Microgateway, Cloud Service Mesh (partial), GKE Gateway (partial), Istio 1.32 (partial), kgateway v2.5.1, Kong Operator, krust-gateway, minkgw, NGINX Gateway Fabric 2.9.0, Portus, Traefik v3.8.0.
- **v1.6, not yet in v1.7:** AWS Load Balancer Controller, Cilium, Envoy Gateway, Gravitee, Higress, Linkerd and others. Absence may only mean the report is not submitted yet.

## Sources
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/versioning.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/introduction.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/crd-management/_index.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress-nginx.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/implementers-guide/_index.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/conformance/_index.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/conformance/levels.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/config/crd/standard/gateway.networking.k8s.io_vap_safeupgrades.yaml
- https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.5-CHANGELOG.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/conformance/reports/

Fetched: 2026-12-24
