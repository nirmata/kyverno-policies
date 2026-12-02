.DEFAULT_GOAL: build-all

K8S_VERSION          ?= $(shell kubectl version --short | grep -i server | cut -d" " -f3 | cut -c2-)
KIND_IMAGE           ?= kindest/node:$(K8S_VERSION)
KIND_NAME            ?= kind
USE_CONFIG           ?= standard
VPOL_MIGRATION_SELECTOR := $(or $(VPOL_MIGRATION_SELECTOR),vpol-migration=new)

TOOLS_DIR                          := $(PWD)/.tools
KIND                               := $(TOOLS_DIR)/kind
KIND_VERSION                       := v0.27.0
HELM                               := $(TOOLS_DIR)/helm
HELM_VERSION                       := v3.10.1
TOOLS                              := $(KIND) $(HELM)

$(KIND):
	@echo Install kind... >&2
	@GOBIN=$(TOOLS_DIR) go install sigs.k8s.io/kind@$(KIND_VERSION)

$(HELM):
	@echo Install helm... >&2
	@GOBIN=$(TOOLS_DIR) go install helm.sh/helm/v3/cmd/helm@$(HELM_VERSION)

.PHONY: install-tools
install-tools: $(TOOLS)

.PHONY: clean-tools
clean-tools: 
	@echo Clean tools... >&2
	@rm -rf $(TOOLS_DIR)

##################
# CHAINSAW TESTS #
##################

.PHONY: test-chainsaw
test-chainsaw:  
	@echo Running chainsaw tests... >&2
	@chainsaw test --config .chainsaw-config.yaml

.PHONY: test-chainsaw-exclude-cel
test-chainsaw-exclude-cel:  
	@echo Running chainsaw tests, excluding CEL folders and vpol-migration tests... >&2
	@chainsaw test --config .chainsaw-config.yaml --exclude-test-regex 'chainsaw/.*-cel' --selector '!vpol-migration'

.PHONY: test-chainsaw-vpol-migration
test-chainsaw-vpol-migration:
	@echo "Running ValidatingPolicy migration tests for selector '$(VPOL_MIGRATION_SELECTOR)'..." >&2
	@out=$$(chainsaw test --config .chainsaw-config.yaml --selector '$(VPOL_MIGRATION_SELECTOR)' 2>&1); \
	rc=$$?; printf '%s\n' "$$out"; [ $$rc -eq 0 ] || exit $$rc; \
	printf '%s\n' "$$out" | grep -q -E 'Passed +tests [1-9]' || { echo "no test matched selector '$(VPOL_MIGRATION_SELECTOR)'" >&2; exit 1; }

.PHONY: test-chainsaw-core-policies
test-chainsaw-core-policies:
	@echo Running chainsaw tests on core policy folders, excluding vpol-migration tests... >&2
	@chainsaw test --config .chainsaw-config.yaml best-practices-k8s rbac-best-practices-vpol pod-security-vpol pod-security rbac-best-practices --selector '!vpol-migration'

## Create kind cluster
.PHONY: kind-create-cluster
kind-create-cluster: $(KIND)
	@echo Create kind cluster... >&2
	@$(KIND) create cluster --name $(KIND_NAME) --image $(KIND_IMAGE)

## Delete kind cluster
.PHONY: kind-delete-cluster
kind-delete-cluster: $(KIND) 
	@echo Delete kind cluster... >&2
	@$(KIND) delete cluster --name $(KIND_NAME)

## Deploy Enterprise Kyverno
.PHONY: kind-deploy-kyverno
kind-deploy-kyverno: $(HELM) 
	@echo Install kyverno chart... >&2
	@$(HELM) repo add nirmata https://nirmata.github.io/kyverno-charts
	@$(HELM) repo update
	@$(HELM) install kyverno nirmata/kyverno -n kyverno --create-namespace --version=$(N4K_VERSION)

## Deploy upstream Kyverno (KYVERNO_CHART_VERSION is the kyverno/kyverno chart version, not the Kyverno version)
.PHONY: kind-deploy-kyverno-upstream
kind-deploy-kyverno-upstream: $(HELM)
	@echo Install upstream kyverno chart... >&2
	@$(HELM) repo add kyverno https://kyverno.github.io/kyverno/
	@$(HELM) repo update
	@$(HELM) install kyverno kyverno/kyverno -n kyverno --create-namespace --version=$(KYVERNO_CHART_VERSION)

## Check Kyverno status 
.PHONY: wait-for-kyverno
wait-for-kyverno: 
	@echo Check kyverno status to be ready... >&2
	@kubectl wait --namespace kyverno --for=condition=ready pod --all --timeout=180s

.PHONY: dry-run-mapped-policies
dry-run-mapped-policies:
	@echo Server dry run of mapped policies... >&2
	@bash .github/scripts/dry-run-mapped-policies.sh
