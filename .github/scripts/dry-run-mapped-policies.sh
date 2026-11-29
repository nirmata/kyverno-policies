#!/usr/bin/env bash
set -euo pipefail

mappings=${1:-compliance/mappings.yaml}
canary=$(dirname "$0")/dry-run-canary.yaml
denied='admission webhook "validate-policy.kyverno.svc" denied the request'
die() { echo "ERROR: $*" >&2; exit 1; }

command -v yq >/dev/null || die "yq not found on PATH"
[ -f "$mappings" ] || die "mappings file not found: $mappings"

keys=$(yq '.policies | length' "$mappings") || die "yq could not parse $mappings"
with_path=$(yq '[.policies[] | select(.path != null)] | length' "$mappings")
[ "$keys" = "$with_path" ] || die "$((keys - with_path)) of $keys entries under .policies have no path"

files=()
while IFS= read -r p; do
  if [ -f "$p" ]; then
    files+=("$p")
  elif [ -d "$p" ]; then
    n=0
    for f in "${p%/}"/*.yaml "${p%/}"/*.yml; do
      if [ -f "$f" ] && grep -qE '^kind: .*Policy$' "$f"; then files+=("$f"); n=$((n + 1)); fi
    done
    [ "$n" -gt 0 ] || die "mapped folder holds no policy file: $p"
  else
    die "mapped path does not exist: $p"
  fi
done < <(yq '.policies[] | (.path, .vpol_path) | select(. != null)' "$mappings")
[ "${#files[@]}" -gt 0 ] || die "no policy files resolved from $mappings"

# Pods can be Ready before Kyverno registers its policy webhook; only that webhook refuses the canary's NotMatch operator.
deadline=$((SECONDS + 180))
until out=$(kubectl create --dry-run=server -f "$canary" 2>&1); grep -qF "$denied" <<<"$out"; do
  [ "$SECONDS" -lt "$deadline" ] || die "policy webhook not live after 180s; last canary result: $out"
  sleep 5
done
echo "policy webhook live: canary refused"

refused=0
for f in "${files[@]}"; do
  if out=$(kubectl create --dry-run=server -f "$f" 2>&1); then
    echo "PASS $f"
  else
    echo "FAIL $f"
    sed 's/^/    /' <<<"$out"
    refused=$((refused + 1))
  fi
done

image=$(kubectl -n kyverno get deploy kyverno-admission-controller \
  -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || echo "unknown Kyverno image")
echo "$refused of ${#files[@]} mapped policy files refused on $image"
[ "$refused" -eq 0 ]
