# Status Conditions and Debugging

## Reading status
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/troubleshooting.md

- Conditions carry `type`, `status`, `reason`, `message` and `observedGeneration`. Read `reason` for the category and `message` for the detail.
- If `observedGeneration` is lower than `metadata.generation`, the condition describes an older spec. The controller is not updating, or the object is out of its scope.
- Controllers write status only for objects chained to their own GatewayClass. A route with a wrong `parentRef` therefore has **no status**, and no event to explain it.
- Where conditions live: GatewayClass and Gateway in `status.conditions`; listeners in `status.listeners[].conditions`; routes in `status.parents[].conditions`; policies in `status.ancestors[].conditions`.
- Polarity differs. `Accepted`, `Programmed` and `ResolvedRefs` should be `True`. `Conflicted`, `PartiallyInvalid`, `OverlappingTLSConfig` and `InsecureFrontendValidationMode` signal a problem when `True`.

```bash
kubectl get httproute -A -o json | python3 scripts/gateway_status.py --file -
kubectl get gateway shared -n infra -o jsonpath='{range .status.listeners[*]}{.name}{" routes="}{.attachedRoutes}{"\n"}{end}'
kubectl describe httproute shop -n shop
```

`gwctl` (github.com/kubernetes-sigs/gwctl) is the project's own inspection tool.

## GatewayClass
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gatewayclass_types.go

| Condition | Reason | Meaning and fix |
|---|---|---|
| `Accepted` | `Pending`, `Waiting` | No controller has processed it. Check that the controller runs and that `spec.controllerName` matches it exactly |
| `Accepted` | `InvalidParameters` | `parametersRef` is missing or invalid |
| `Accepted` | `Unsupported` | The controller cannot support this class |
| `SupportedVersion` (experimental) | `UnsupportedVersion` | The controller does not recognize the CRD bundle version. It may continue on best effort, or refuse the class |

## Gateway
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go

| Condition | Reason | Meaning and fix |
|---|---|---|
| `Accepted` | `ListenersNotValid` | At least one listener is invalid; read `status.listeners[]` |
| `Accepted` | `UnsupportedAddress`, `InvalidParameters` | Fix `spec.addresses` or the infrastructure parameters |
| `Programmed` | `AddressNotAssigned` | No address yet; check the load balancer controller or quota |
| `Programmed` | `AddressNotUsable` | The requested address cannot be used |
| `Programmed` | `NoResources` | Not enough infrastructure capacity |
| `Programmed` | `Invalid`, `Pending` | Invalid configuration, or still in progress |
| `InsecureFrontendValidationMode` | `ConfigurationChanged` | Client-certificate validation is in `AllowInsecureFallback` |

## Listener
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/api-overview.md

| Reason | Fix |
|---|---|
| `InvalidCertificateRef` | Secret must exist and be of type `kubernetes.io/tls` |
| `RefNotPermitted` | Add a ReferenceGrant in the Secret's namespace, from kind `Gateway` |
| `InvalidRouteKinds` | `allowedRoutes.kinds` lists a kind that does not fit the protocol |
| `PortUnavailable`, `UnsupportedProtocol` | Use a port or protocol the implementation supports |
| `NoValidCACertificate`, `InvalidCACertificateRef`, `InvalidCACertificateKind` | Fix the client-validation CA; Core is a ConfigMap with `ca.crt` |
| `HostnameConflict`, `ProtocolConflict` | Listeners must be distinct: protocol + port + hostname for HTTP, HTTPS and TLS; protocol + port for TCP and UDP |
| `OverlappingHostnames`, `OverlappingCertificates` | Risk of HTTP/2 connection reuse across listeners; see `encryption.md` |

**Unresolved in the docs:** the API overview says one conflicted listener makes the whole Gateway invalid and not Accepted, while other text allows partial acceptance. Do not rely on healthy listeners surviving a conflict. Test your implementation before adding listeners to a production Gateway.

`attachedRoutes: 0` on a listener that should have routes: go to the route's `status.parents[]`.

## Routes
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/shared_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/traffic-matching.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/hostnames.md

| Condition | Reason | Fix |
|---|---|---|
| `Accepted` | `NotAllowedByListeners` | Widen the listener's `allowedRoutes` (namespace or kind) |
| `Accepted` | `NoMatchingListenerHostname` | Make hostnames intersect. A wildcard covers one or more labels, never the bare domain |
| `Accepted` | `NoMatchingParent` | Correct `sectionName` or `port`. One docs page says such a `parentRef` is ignored, so also check for a missing parent entry |
| `Accepted` | `UnsupportedValue` | Feature not implemented; check `status.supportedFeatures` on the class |
| `Accepted` | `IncompatibleFilters` | Split conflicting filters into separate rules |
| `Accepted` | `Pending` | Not reconciled yet |
| `ResolvedRefs` | `RefNotPermitted` | ReferenceGrant in the **backend's** namespace. By design the status does not say whether the target exists |
| `ResolvedRefs` | `BackendNotFound` | Service name, namespace |
| `ResolvedRefs` | `InvalidKind` | Backend kind not supported, such as an InferencePool on an ordinary Gateway |
| `ResolvedRefs` | `UnsupportedProtocol` | Service port `appProtocol` not supported |
| `PartiallyInvalid` | | Some rules are invalid |

ReferenceGrant or `allowedRoutes`? Route to Gateway attachment uses `allowedRoutes`. References **out of** a Gateway or Route, to Secrets and Services, use ReferenceGrant.

## ListenerSet
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/listenerset_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/listenerset.md

| Reason | Fix |
|---|---|
| `NotAllowed` | Gateway `spec.allowedListeners.namespaces.from` defaults to `None`; opt in |
| `ParentNotAccepted` | Fix the parent Gateway first |
| `ListenersNotValid` | Read the per-entry conditions; a set can be partly accepted |
| `ListenerConflict` | An entry lost to the Gateway or an older ListenerSet; it gets no traffic |
| `TooManyListeners` | Beyond the implementation's limit |

`status.attachedListenerSets` on the Gateway counts the sets.

## Policies
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/policy_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/policy/backendtlspolicy.md

- `Accepted` reasons: `Accepted`, `Conflicted`, `Invalid`, `TargetNotFound`.
- BackendTLSPolicy adds `NoValidCACertificate`, `InvalidCACertificateRef` and `InvalidKind`. CA references cannot cross namespaces.

## Status is clean but traffic is wrong
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/httproute.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/traffic-matching.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/mesh-overview.md

| Symptom | Check |
|---|---|
| 404 | No rule matched on the one listener chosen. A more specific listener hostname captures the request and there is no fallback |
| 500 | Rule with neither `backendRefs` nor a responding filter |
| Wrong backend | Precedence: hostname, `Exact`, longest prefix, method, header count, query count, then oldest route |
| Hostname moved to another team's route | An older route that adds a hostname later beats a newer route that already had it |
| Mesh requests rejected after adding a route | A route on a Service drops the default behavior; add a catch-all |

## Sources
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/troubleshooting.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/api-overview.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/traffic-matching.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/hostnames.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/mesh-overview.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/httproute.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/listenerset.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/policy/backendtlspolicy.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gatewayclass_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/listenerset_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/policy_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/shared_types.go

Fetched: 2026-12-24
