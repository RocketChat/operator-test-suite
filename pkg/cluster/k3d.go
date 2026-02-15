package cluster

import (
	"github.com/rocketchat/operator-test-suite/pkg/utils"
	"k8s.io/apimachinery/pkg/runtime"
	"k8s.io/client-go/tools/clientcmd"
	"sigs.k8s.io/controller-runtime/pkg/client"
)

type k3dCluster struct {
	name string
}

type K3dCluster interface {
	Start() error
	Stop() error
	Delete() error
	Kubeconfig() ([]byte, error)
	Kubectl() (*utils.Kubectl, error)
	K8sClient(scheme *runtime.Scheme) (*client.Client, error)
	Name() string
}

func NewK3dCluster(name string) k3dCluster {
	return k3dCluster{name}
}

func (k k3dCluster) Start() error {
	// stdout, err := Run("k3d", "cluster", "create", k.name, "--kubeconfig-update-default=false", "--kubeconfig-switch-context=false", "--no-lb", "--no-rollback", "--wait", "-s1", "-a1")
	return utils.Make("k3d-cluster", utils.MakeVar("NAME", k.name))
}

func (k k3dCluster) Stop() error {
	return utils.RunStreamOutput("k3d", "cluster", "stop", k.name)
}

func (k k3dCluster) Delete() error {
	return utils.RunStreamOutput("k3d", "cluster", "delete", k.name)
}

func (k k3dCluster) Kubeconfig() ([]byte, error) {
	kubeconfig, err := utils.Run("k3d", "kubeconfig", "show", k.name)
	if err != nil {
		return nil, err
	}

	return kubeconfig, nil
}

func (k k3dCluster) Kubectl() (*utils.Kubectl, error) {
	kubeconfig, err := k.Kubeconfig()
	if err != nil {
		return nil, err
	}

	kk := utils.NewKubectl(kubeconfig)

	return &kk, nil
}

func (k k3dCluster) K8sClient(scheme *runtime.Scheme) (*client.Client, error) {
	kubeconfig, err := k.Kubeconfig()
	if err != nil {
		return nil, err
	}

	cfg, err := clientcmd.RESTConfigFromKubeConfig(kubeconfig)
	if err != nil {
		return nil, err
	}

	k8s, err := client.New(cfg, client.Options{Scheme: scheme})

	return &k8s, err
}
