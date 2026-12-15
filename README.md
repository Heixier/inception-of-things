### Part 3 (k3d and ArgoCD)
### Public manifest repository
[![rsiah](https://img.shields.io/badge/github-rsiah-%23007fff?logo=github)](https://github.com/Heixier/rsiah)


> :grey_exclamation: **Note:** This project was done inside an [Ubuntu 26.10](https://releases.ubuntu.com/stonking/) VM. The instructions here still work within modern Debian-based distributions, but not outside of that (e.g. RHEL, CentOS, Rocky, Arch, etc.).

### Getting started
To begin with part 3, we need to first:
> write a script to install all the necessary packages and tools during your defense

#### Necessary packages
So, what are our necessary packages? Well, other than (obviously) [**k3d**](https://k3d.io/stable/#requirements), we also need the following:
- [![docker](https://img.shields.io/badge/docker-white?logo=docker)](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository) for k3d to run
- [![kubectl](https://img.shields.io/badge/kubectl-white?logo=kubernetes)](https://kubernetes.io/docs/reference/kubectl/) for Kubernetes
- [![ansible](https://img.shields.io/badge/ansible-%23EE0000?logo=Ansible)](https://docs.ansible.com/projects/ansible/latest/installation_guide/intro_installation.html#id10) for provisioning

> We don't strictly need [**ArgoCD CLI**](https://argo-cd.readthedocs.io/en/stable/cli_installation/) as the combination of Docker CLI, kubectl, and ArgoCD's web UI is more than enough for this project, so it will be skipped.

#### Script
We need to bootstrap Ansible in order to continue with the rest of our provisioning, and for that we can write a small Bash script to first install Ansible before running our playbook. 
```bash
#!/bin/bash

SCRIPT_DIR="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 || exit; pwd -P)"

warn_if_user_is_root () {
	if [[ "$EUID" -eq 0 ]]; then
		printf "Warning: running this as root will restrict regular user access to the cluster\n"
	fi
}

ensure_ansible_is_installed () {
	if ! command -v ansible-playbook >/dev/null ; then
		sudo apt update
		sudo apt install ansible -y
	fi
}

main () {
	warn_if_user_is_root
	if ! ensure_ansible_is_installed; then
		printf "Error installing Ansible\n"
		return 1
	fi
	
	# Run the playbook
	sudo ansible-playbook "$SCRIPT_DIR/site.yml" --tags=all -e "ansible_user=$USER"
}

main
```
This script is saved as [**p3.sh**](https://github.com/Heixier/inception-of-things/blob/rz/p3/scripts/p3.sh) in the p3 directory. In order to apply any group changes made by the script, run `newgrp docker`, `su -l $USER` or log out and log back in again.
> Yes, you will need to install an additional package like `util-linux-extra` in order to run the `newgrp` command. I have included it in my Ansible playbook, however it is not strictly necessary as you can just log out and log in again to achieve the same effect.

#### Installing dependencies
Now that we have a script to bootstrap Ansible, we are still left with the rest of the dependencies to install. Thankfully, we can Ansible from now onwards, so we can easily view our changes at a glance. We'll go through each one by one:
- To install docker, reference the [docker apt instructions](https://docs.docker.com/engine/install/debian/#install-using-the-repository) implement it using Ansible's [deb822_repository module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/deb822_repository_module.html)


- Use Ansible's [get_url_module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/get_url_module.html) to install both [kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/#install-kubectl-binary-with-curl-on-linux) and [k3d](https://github.com/k3d-io/k3d/releases) binaries using stable compatible versions to somewhere on PATH like `/usr/local/bin` 


- Use the [k3d config file](https://k3d.io/v5.8.3/usage/configfile/#all-options-example) to add the [ArgoCD Helm chart](https://github.com/argoproj/argo-helm) and the ArgoCD [Application](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/) manifests as volumes into [/var/lib/rancher/k3s/server/manifests](https://docs.k3s.io/installation/packaged-components) so k3s will automatically load them


- Configure the ArgoCD [Helm chart](https://docs.k3s.io/add-ons/helm) by referencing the [argo-cd chart documentation](https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd). Keep in mind that values in quotes means everything in the quotes is the name of the key itself.


- Configure Ingress just like in p2 for both argocd-server service and our app's service, if you want to use NodePort directly make sure the port (for docker/k3d) was configured earlier in the k3d config file. However, it is strongly recommended to use the load balancer
