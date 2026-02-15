NAME ?= controller-tests

# Reusable kubectl command with kubeconfig
# KUBECTL_WITH_CONFIG = k3d kubeconfig print ${NAME} > /tmp/${NAME}.kube.config && KUBECONFIG=/tmp/${NAME}.kube.config kubectl
KUBECTL_WITH_CONFIG = KUBECONFIG=/tmp/${NAME}.kube.config kubectl

.PHONY: k3d-cluster
k3d-cluster:
	test -d tests/k3d/disk || mkdir -pv tests/k3d/disk
	k3d cluster list -o json | jq '.[].name' -r | grep -q ${NAME} || \
		k3d cluster create ${NAME} --kubeconfig-update-default=false --kubeconfig-switch-context=false --no-lb --no-rollback --wait -s1 -a1 --volume $(PWD)/tests/k3d/disk:/disk --k3s-arg "--disable=local-storage@server:*"
	k3d kubeconfig print ${NAME} > /tmp/${NAME}.kube.config
	
.PHONY: k3d-add-storageclass
k3d-add-storageclass: k3d-cluster
	$(KUBECTL_WITH_CONFIG) apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/v0.0.34/deploy/local-path-storage.yaml
	$(KUBECTL_WITH_CONFIG) apply -f tests/assets/k3d/local-path-config.yaml
	$(KUBECTL_WITH_CONFIG) rollout restart deployment/local-path-provisioner -n local-path-storage
	$(KUBECTL_WITH_CONFIG) rollout status deployment/local-path-provisioner -n local-path-storage
	$(KUBECTL_WITH_CONFIG) annotate storageclass local-path storageclass.kubernetes.io/is-default-class- || true
	$(KUBECTL_WITH_CONFIG) apply -f tests/assets/k3d/manual-storageclass.yaml

.PHONY: k3d-destroy
k3d-destroy:
	k3d cluster delete ${NAME}
	rm -f /tmp/${NAME}.kube.config

# Example: make k3d-kubectl NAME=airlock-test get pods \\-A
k3d-kubectl:
ifndef NAME
	$(error NAME is required. Usage: make k3d-kubectl NAME=my-cluster [kubectl args...])
endif
	$(KUBECTL_WITH_CONFIG) $(wordlist 2, $(words $(MAKECMDGOALS)), $(MAKECMDGOALS))

# Support for passing commands after the target name
%::
	@: