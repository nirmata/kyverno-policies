# RBAC Best Practices


These are collections of policies which implement RBAC Best Practices as recommended in the Kubernetes documentation - https://kubernetes.io/docs/concepts/security/rbac-good-practices/


## Installing the RBAC Best Practices policies
Use kustomize to install the policies.

```sh
kubectl apply -k .
```

These are Kyverno CEL policies (`policies.kyverno.io/v1alpha1`): five `ValidatingPolicy` and one `MutatingPolicy` (`disable-automount-sa-token`). They need Kyverno 1.15 or later, and replace the `ClusterPolicy` versions in `rbac-best-practices`, which Kyverno 1.20 no longer enforces.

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
