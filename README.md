### Part 3
### Manifest repository
[rsiah](https://github.com/Heixier/rsiah)


#### Instructions
- To install docker, reference the [docker apt instructions](https://docs.docker.com/engine/install/debian/#install-using-the-repository) implement it using Ansible's [deb822_repository module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/deb822_repository_module.html)


- Use Ansible's [get_url_module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/get_url_module.html) to install both [kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/#install-kubectl-binary-with-curl-on-linux) and [k3d](https://github.com/k3d-io/k3d/releases) binaries using stable compatible versions to somewhere on PATH like `/usr/local/bin` 


- Use the [k3d config file](https://k3d.io/v5.8.3/usage/configfile/#all-options-example) to add the [ArgoCD Helm chart](https://github.com/argoproj/argo-helm) and the ArgoCD [Application](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/) manifests as volumes into [/var/lib/rancher/k3s/server/manifests](https://docs.k3s.io/installation/packaged-components) so k3s will automatically load them


- Configure the ArgoCD [Helm chart](https://docs.k3s.io/add-ons/helm) by referencing the [argo-cd chart documentation](https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd). Keep in mind that values in quotes means everything in the quotes is the name of the key itself.


- Configure Ingress just like in p2 for both argocd-server service and our app's service, if you want to use NodePort directly make sure the port (for docker/k3d) was configured earlier in the k3d config file. However, it is strongly recommended to use the load balancer
