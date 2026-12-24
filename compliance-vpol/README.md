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

Every policy folder has `samples/` with one resource per file (`good/` and `bad/`, plus `skip/` or `update/`
where a policy needs them), the expected policy report results (`samples/expected-reports.yaml`, and
`samples/expected-no-result.yaml` for resources that must get no pass or fail result), and two chainsaw tests
that read the same files: `e2e/` for the copy and `e2e-legacy/` for the legacy policy. Each test first sets
the policy to deny and checks that every good and skip sample is admitted, every bad sample is refused with
an error that names the policy, and each update sample gets the result its test names (admitted, or refused
with that error), then sets it to audit and checks the expected results. CI runs
the `e2e/` tests on upstream Kyverno 1.17.2, 1.19.2 and 1.20.0, and the `e2e-legacy/` tests on 1.19.2.

## Known differences from the legacy policies

- **Deletes.** In Enforce mode the legacy `require-ingress-tls`, `restrict-cluster-admin-binding`,
  `restrict-secret-role-access` and `restrict-pod-creation-access` also refuse the delete of a resource
  that fails them (measured on Kyverno 1.19.2). The copies check create and update only, so such a delete
  is allowed.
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
  `compliance-vpol/cis/common/reports-controller-rbac.yaml`).
- **`restrict-secrets-as-env-vars`.** In Enforce the legacy policy also refuses the delete of a failing Pod, and also checks ReplicationControllers (through autogen) and the `pods/ephemeralcontainers` subresource (as `kubectl debug` uses); the copy checks create and update of Pods and, through autogen, of Pod controllers other than ReplicationController, so its `gap/` ReplicationController sample and an ephemeral container with a `secretKeyRef` env are admitted. Its message is fixed text, with no Pod name.
- **Same name as a `best-practices-k8s` policy.** `best-practices-k8s/restrict_node_port` is a `v1alpha1` ValidatingPolicy also named `restrict-nodeport`; applying both makes the last one applied win, so install one or the other.
- **`require-pod-probes` shares its name with `best-practices-k8s/require_probes`,** a `v1alpha1` ValidatingPolicy; applying both makes the last one applied win, so install one or the other. Not a difference: like the legacy policy, the copy checks Pods and, through autogen, DaemonSets, Deployments and StatefulSets only (not CronJobs), and containers, not init containers.

Not a difference: like the legacy policies, `restrict-secret-role-access` and `restrict-pod-creation-access`
flag a role when the resource and the verb appear anywhere in it, even in different rules.
