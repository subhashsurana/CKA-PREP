# Step 1
# The key defining factor in the criteria is network policies, Flannel doesn't support network policies,
# Calico does. We can confirm this by running the following
curl -sL https://github.com/flannel-io/flannel/releases/download/v0.26.1/kube-flannel.yml | grep network
# We see nothing relating to networks in the flannel yaml, now lets try Calico
curl -sL https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml
# We see several references to networks and network policies, therefore we know Calico is the choice

# Step 2
# We need to apply the Calico operator manifest
k create -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml

# Step 3 create a default Installation so Calico components are actually deployed
# First identify the cluster pod CIDR and use that value in the Installation resource
k get nodes -o jsonpath='{.items[0].spec.podCIDR}'
cat <<EOF | k apply -f -
apiVersion: operator.tigera.io/v1
kind: Installation
metadata:
  name: default
spec:
  calicoNetwork:
    bgp: Disabled
    ipPools:
    - cidr: <cluster-pod-cidr>
      encapsulation: VXLAN
      natOutgoing: Enabled
      nodeSelector: all()
EOF

# Step 4 check everything has been deployed
k get all -n tigera-operator
# You should also see Calico data plane components coming up
k get pods -n calico-system
# We should see pods, deployments and replicasets
