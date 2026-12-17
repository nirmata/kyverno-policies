# RBAC Best Practices


These are collections of policies which implement RBAC Best Practices as recommended in the Kubernetes documentation - https://kubernetes.io/docs/concepts/security/rbac-good-practices/


## Installing the RBAC Best Practices policies
Use kustomize to install the policies.

```sh
kubectl apply -k .
```

These are Kyverno CEL policies (`policies.kyverno.io/v1alpha1`): five `ValidatingPolicy` and one `MutatingPolicy` (`disable-automount-sa-token`). They need Kyverno 1.15 or later, and replace the `ClusterPolicy` versions in `rbac-best-practices`, which Kyverno 1.20 no longer enforces.

The kustomization also installs the ClusterRole `kyverno:reports-controller:rbac-best-practices-vpol` (`reports-rbac/`): read-only access to Roles, ClusterRoles, RoleBindings and ClusterRoleBindings, labelled `rbac.kyverno.io/aggregate-to-reports-controller: "true"` so Kyverno adds it to its reports controller. Kyverno's default reports controller permissions exclude RBAC objects; without the role four of the ValidatingPolicies stay `READY false` (`RBACPermissionsGranted=False`, "missing permissions") and are not background-scanned, although they are still enforced at admission. Applying it needs permission to create ClusterRoles. The Nirmata Kyverno Operator applies it from a PolicySet only with `policySet.allowReportsRbac=true`; otherwise it skips the role and the operator's Helm chart creates an equivalent one for the built-in `rbac-best-practices-cel` policy set.

`restrict-automount-sa-token` audits, like the legacy policy, and requires `automountServiceAccountToken: false` on every Pod not labelled `app.kubernetes.io/part-of: policy-reporter` (it used to deny, and passed any Pod with a custom ServiceAccount); unlike the legacy policy it does not check ReplicationControllers, and on a controller it reads the Pod template's labels for that exclusion. Its `e2e-new/` and `e2e-legacy/` tests (label `vpol-migration`, run by the upstream Kyverno CI arms) share `samples/`.

`restrict-clusterrole-nodesproxy` matches `*` and `?` in a `resources` value as globs against `nodes/proxy`, like the legacy policy (it used to match only the literal `nodes/proxy`), and passes an aggregated ClusterRole, which arrives with `rules: null`. Unlike the legacy policy in Enforce, in Deny it does not refuse the delete of a failing ClusterRole, and it refuses an update of a ClusterRole that already fails (the legacy policy allows existing violations). Its `e2e-new/` and `e2e-legacy/` tests (label `vpol-migration`, run by the upstream Kyverno CI arms) share `samples/`.

`restrict-escalation-verbs-roles` matches `*` and `?` in `apiGroups`, `resources` and `verbs` values as globs, like the legacy policy (it used to match only the literal values), and counts a missing key (a `nonResourceURLs` rule, or a ClusterRole with no `rules`, as an aggregated one arrives) as no match, where it used to error. Its `e2e-new/` and `e2e-legacy/` tests (label `vpol-migration`, run by the upstream Kyverno CI arms) share `samples/`; the `inline/` aggregated ClusterRole is admitted by both, and `e2e-new/` also checks that the twin reports it as `pass`. Unlike the legacy policy in Enforce, in Deny it refuses an update of a role that already fails (the legacy policy allows existing violations).

`restrict-binding-system-groups` and `restrict-wildcard-resources` behave like their legacy policies on create (like its legacy policy, `restrict-binding-system-groups` checks `roleRef.name`, not the subject group), and `restrict-wildcard-resources`, like its legacy policy, refuses an aggregated ClusterRole (`rules: null`) with an evaluation error. Unlike the legacy policies in Enforce, in Deny they refuse an update of a binding or role that already fails (the legacy policies allow existing violations), and `restrict-wildcard-resources` does not refuse the delete of a failing role. Their `e2e-new/` and `e2e-legacy/` tests (label `vpol-migration`, run by the upstream Kyverno CI arms) share `samples/`.

Verify if policies are installed
```sh
kubectl get validatingpolicies.policies.kyverno.io
NAME                              ...   READY
restrict-automount-sa-token             true
restrict-binding-system-groups          true
restrict-clusterrole-nodesproxy         true
restrict-escalation-verbs-roles         true
restrict-wildcard-resources             true

kubectl get mutatingpolicies.policies.kyverno.io
NAME                         ...   READY
disable-automount-sa-token         true
```
