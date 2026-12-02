# ValidatingPolicy copies of legacy ClusterPolicies

Kyverno 1.20 no longer accepts create or update of the legacy `kyverno.io` policy types. The folders
`compliance-vpol/` and `multitenancy-benchmarks-vpol/` hold `policies.kyverno.io/v1` ValidatingPolicy
copies of policies that still ship as `kyverno.io/v1` ClusterPolicy. Each copy mirrors the path of its
legacy file and keeps the same `metadata.name`, so policy reports for both name the same policy. The legacy
files are unchanged and stay in place. `compliance/mappings.yaml` records each copy as `vpol_path`.

## Supported Kyverno versions

| Kyverno | Legacy ClusterPolicy | ValidatingPolicy copy (`policies.kyverno.io/v1`) |
|---|---|---|
| 1.14 to 1.16 | yes | no (the `v1` API is served from 1.17.0) |
| 1.17 to 1.19 | yes (deprecated) | yes |
| 1.20 | refused | yes |

## How each copy is checked

Every policy folder has `samples/` with one resource per file (`good/` and `bad/`, plus `skip/`, `update/`,
`gap/` or `inline/` where a policy needs them), the expected policy report results (`samples/expected-reports.yaml`, and
`samples/expected-no-result.yaml` for resources that must get no pass or fail result), and two chainsaw tests
that read the same files: `e2e/` for the copy and `e2e-legacy/` for the legacy policy. Each test first sets
the policy to deny and checks that every good and skip sample is admitted, every bad sample is refused
with an error that names the policy and each `update/` sample gets the result its test names, then sets
it to audit and checks the expected results. CI runs
the `e2e/` tests on upstream Kyverno 1.17.2, 1.19.2 and 1.20.0, and the `e2e-legacy/` tests on 1.19.2.
`gap/` and `inline/` samples are kept out of `expected-reports.yaml`; each test sets its own expectation for
them, or none where the legacy result is not measured.

The five RBAC twins in `rbac-best-practices-vpol/` are not copies: they are `policies.kyverno.io/v1alpha1`
ValidatingPolicies edited in place (the `v1alpha1` API is served from Kyverno 1.14 to 1.20.0). Their legacy
compliance annotations are restored. They keep their old unlabelled `e2e/` test, which also runs on the
Kyverno 1.14 and 1.15 builds, and have `samples/`, `e2e-new/` and `e2e-legacy/` beside it, labelled like the
tests above. `make test-chainsaw-core-policies` skips the labelled tests.

## New copies and fixed twins

| Policy | Folder | API version | Differences from the legacy policy |
|---|---|---|---|
| `restrict-automount-sa-token` | `rbac-best-practices-vpol/` (in place) | `v1alpha1` | Audit and `automountServiceAccountToken: false` required, as legacy (the twin used to deny and to pass any custom ServiceAccount). The `policy-reporter` exclusion is unchanged and, like legacy, handles a Pod with no labels. Template versus controller labels, and the ReplicationController gap (below). |
| `restrict-clusterrole-nodesproxy` | `rbac-best-practices-vpol/` (in place) | `v1alpha1` | A `resources` value with `*` or `?` is matched as a glob against `nodes/proxy`, as legacy. An aggregated ClusterRole (no `rules`) passes the twin and, on Kyverno 1.19.2, the legacy policy. |
| `restrict-escalation-verbs-roles` | `rbac-best-practices-vpol/` (in place) | `v1alpha1` | `apiGroups`, `resources` and `verbs` values are globs, as legacy. A missing key (a `nonResourceURLs` rule, a ClusterRole with no `rules`) counts as no match, where the twin used to error. The legacy result for no `rules` is not measured. |
| `restrict-binding-system-groups` | `rbac-best-practices-vpol/` (in place) | `v1alpha1` | None found. Both check `roleRef.name`, not the subject group. |
| `restrict-wildcard-resources` | `rbac-best-practices-vpol/` (in place) | `v1alpha1` | None found. The legacy result for a ClusterRole with no `rules` is not measured. |
| `restrict-nodeport` | `compliance-vpol/common/` | `v1` | None found. |
| `require-pod-probes` | `compliance-vpol/common/` | `v1` | Autogen covers `daemonsets`, `deployments` and `statefulsets` only, as legacy, so a CronJob is not checked. Containers only, not init containers, as legacy. |
| `restrict-secrets-as-env-vars` | `compliance-vpol/cis/eks/` | `v1` | The ReplicationController and ephemeral-container gaps (below). The message is fixed text, with no Pod name. |

## Known differences from the legacy policies

- **Deletes.** In Enforce mode the legacy `require-ingress-tls`, `restrict-cluster-admin-binding`,
  `restrict-secret-role-access`, `restrict-pod-creation-access`, `restrict-clusterrole-nodesproxy`,
  `restrict-wildcard-resources` and `restrict-secrets-as-env-vars` also refuse the delete of a resource
  that fails them, and legacy `restrict-escalation-verbs-roles` allows it (measured on Kyverno 1.19.2).
  The copies and twins check create and update only, so such a delete is allowed.
- **Skipped resources.** Where the legacy policy reports `skip` or nothing (a ClusterRoleBinding to a role
  other than `cluster-admin` in `restrict-cluster-admin-binding`, the system namespaces that
  `require-pss-labels` excludes), the copy writes a `skip` result on Kyverno 1.17.2 and no result on 1.19.2
  and 1.20.0 (1.18 is not tested). Pass and fail are the same on every tested version.
- **RBAC kinds need reports-controller read access.** `restrict-cluster-admin-binding`,
  `restrict-secret-role-access` and `restrict-pod-creation-access` match Roles, ClusterRoles or
  ClusterRoleBindings. With background scanning on, a ValidatingPolicy is ready only when Kyverno's reports
  controller can list what it matches, and the default chart does not grant that for these kinds. Without
  it the copy stays not ready, while the legacy policy shows ready but writes no background results for
  them. Grant read access with the chart value `reportsController.rbac.clusterRole.extraResources`, or with
  a ClusterRole that carries the label `rbac.kyverno.io/aggregate-to-reports-controller: "true"` (see
  `compliance-vpol/cis/common/reports-controller-rbac.yaml`). `restrict-binding-system-groups`,
  `restrict-clusterrole-nodesproxy`, `restrict-escalation-verbs-roles` and `restrict-wildcard-resources`
  need the same access (`restrict-binding-system-groups` also matches RoleBindings, which that file grants
  too); their `e2e-new/` and `e2e-legacy/` tests apply that file.
- **ReplicationController.** Legacy Pod policies also generate a rule for ReplicationControllers; a
  ValidatingPolicy without an `autogen` block does not. For `restrict-automount-sa-token` and
  `restrict-secrets-as-env-vars`, a ReplicationController with `replicas: 0` and a failing Pod template is
  refused by the legacy policy in Enforce and reported as `fail`, while the twin and the copy admit it and
  write no `pass` or `fail` result. `require-pod-probes` covers the same three controllers in both.
- **Ephemeral containers.** The legacy `restrict-secrets-as-env-vars` also checks the
  `pods/ephemeralcontainers` subresource, which adds a container to a running Pod (as `kubectl debug` does).
  The copy matches `pods` only, so an ephemeral container with a `secretKeyRef` env is refused by the legacy
  policy in Enforce (Kyverno 1.19.2) and admitted by the copy in Deny (1.17.2, 1.19.2 and 1.20.0). The
  copy's background result for such a Pod is not measured.
- **Template versus controller labels.** On a Deployment or CronJob, the `restrict-automount-sa-token` twin
  reads the labels of the pod template for its `policy-reporter` exclusion, and the legacy policy reads the
  controller's labels. A CronJob labelled `app.kubernetes.io/part-of: policy-reporter` with a failing
  template is skipped by legacy and judged by the twin. Not fixed.
- **Same name as a `best-practices-k8s` policy.** `best-practices-k8s/` already holds ValidatingPolicies named
  `restrict-nodeport` and `require-pod-probes`. Applying both sets makes the last one applied win, so install
  one or the other. `best-practices-k8s/require_probes` names the controllers by kind (`DaemonSet`). On
  Kyverno 1.17.2 that gives no autogen (unknown names are dropped). On 1.20.0 the generated rule matches
  resources named `DaemonSet`, `Deployment` and `StatefulSet`, so a Deployment with a failing Pod template is
  admitted, and the policy is not ready for background reports (it asks for read access to those names).
  1.19.2 is not tested. It stays as it is, in Deny. The copy in `compliance-vpol/common/` uses the lowercase
  plurals.
- **Remediate files in the vpol folders.** `pod-security-vpol/baseline/disallow-host-process/` and
  `pod-security-vpol/baseline/disallow-privileged-containers/` each hold a `remediate-*.yaml`
  `kyverno.io/v1` ClusterPolicy. The mapped dry run reads it, and Kyverno 1.20 refuses it.
- **What a twin user sees change.** `restrict-automount-sa-token` moves from Deny to Audit and is stricter
  (a Pod with a custom ServiceAccount and no setting now fails). `restrict-clusterrole-nodesproxy` and
  `restrict-escalation-verbs-roles` are stricter on glob values. `restrict-escalation-verbs-roles` is looser on
  missing keys. `restrict-clusterrole-nodesproxy`, `restrict-escalation-verbs-roles` and
  `restrict-wildcard-resources` no longer error on an aggregated ClusterRole, which arrives with `rules: null`.
  These three and `restrict-binding-system-groups` now match `apiVersions: ["v1"]` instead of `["*"]`; with
  `*` Kyverno resolves no kind for the background scan, so they wrote no background results.
- **Older builds.** The two glob matchers use CEL `replace` and `matches`. On the Kyverno 1.14 and 1.15
  builds only the twins' old `e2e/` tests exercise them.
- **`disable-automount-sa-token`.** It is a `kyverno.io/v1` mutation, not a ValidatingPolicy, so its
  `vpol_path` is removed from `compliance/mappings.yaml` until it is converted to a MutatingPolicy.

Not a difference: like the legacy policies, `restrict-secret-role-access` and `restrict-pod-creation-access`
flag a role when the resource and the verb appear anywhere in it, even in different rules.
