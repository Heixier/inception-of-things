# Part 3 (k3d and ArgoCD)
## Public manifest repository
[![rsiah](https://img.shields.io/badge/github-rsiah-%23007fff?logo=github)](https://github.com/Heixier/rsiah)


> :grey_exclamation: **Note:** This project was done inside an [Ubuntu 26.10](https://releases.ubuntu.com/stonking/) VM. It should be compatible with Debian, but it currently not written for other distributions like CentOS, Arch, Rocky, Alpine, etc.
## Necessary packages

According to the instructions, we need to first `write a script to install all the necessary packages and tools during your defense`.  
<details>
	<Summary>Note on <b>git</b></Summary>
	<br>
	<ul>
		<li>The <b>git</b> package will still need to be manually installed beforehand, as it does not come with current standard Ubuntu installs, and you need a way to get the install script on the system somehow or another.<br></li>
		<li>You can bring a portable storage device with the script + git install step in order to bootstrap the system, but how do you <i>automatically</i> install such a thing without some kind of mechanical contraption?<br></li>
		<li>You could also create a VirtualBox image with git pre-installed, that way you can start with git, but at that point you might as well also pre-install the entire project. The only thing stopping you would be some kind of moral boundary or self-imposed principle.<br></li>
		<li>Therefore, the choice for this project is to <b>manually run <code>sudo apt install git</code></b>, because regardless of how you do it, git needs to be installed in order to even clone the repository for the evaluation, meaning git is outside of the project's scope.</li>
	</ul>
</details>

We know we need (obviously) [**k3d**](https://k3d.io/stable/#requirements), which requires [**docker**](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository).   
Then, in order to interact with our cluster, we will use [**kubectl**](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/) and [**ansible**](https://docs.ansible.com/projects/ansible/latest/installation_guide/intro_installation.html#selecting-an-ansible-package-and-version-to-install) for provisioning.

> Optionally, you can install [**ArgoCD CLI**](https://argo-cd.readthedocs.io/en/stable/cli_installation/) to control the ArgoCD server from the CLI, if you prefer, but it was not necessary in my case.

## Script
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
	ansible-playbook "$SCRIPT_DIR/site.yml" --tags=all
}

main
```
This script is saved as [**p3.sh**](https://github.com/Heixier/inception-of-things/blob/main/p3/scripts/p3.sh) in the p3 directory. In order to apply any group changes made by the script, run `newgrp docker`, `su -l $USER` or log out and log back in again.
> :bulb: You may need to install an additional package like `util-linux-extra` in order to run the `newgrp` command. I have included it in my playbook, however it is not strictly necessary as you can just log out and log in again to achieve the same effect.

#### Installing dependencies
Now that Ansible is installed, we can use it to configure and install everything else we need.

#### Docker
Let's start with installing docker. For ease of maintainance, we'll use the package manager route. Let's take a look at the [Docker documentation](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository) to get started.  

The instructions provide us with a Bash script:  
```bash
# Add Docker's official GPG key:
sudo apt update
sudo apt install ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

# Add the repository to Apt sources:
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

sudo apt update
```
While we could run Ansible's `ansible.builtin.shell` module and have Ansible run it as is, when using Ansible, it is [best to use modules whenever available](https://www.reddit.com/r/ansible/comments/11cgq88/should_i_use_builtin_modules_over_commandshell/).  
Let's break it down one section at a time.
```
1 sudo apt update  

2 sudo apt install ca-certificates curl  

3 sudo install -m 0755 -d /etc/apt/keyrings  

4 sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc   

5 sudo chmod a+r /etc/apt/keyrings/docker.asc  
```
In order to decide what we need, let's investigate each line to try and find out what we're trying to achieve here:  
```
1 This first part wants to update our package repository. Why?   

2 I see, it's because we want to install the latest ca-certificate and `curl` packages. But what do we need them for?  

3 Before that, we ensure that the folder /etc/apt/keyrings exists with the proper permissions. Why?  

4 Now we use `curl` to download a file from https://download.docker.com/linux/ubuntu/gpg.  
  The `-o` flag indicates a specific destination for the output, and that destination is in... /etc/apt/keyrings!  
  That explains both step 2 and 3.

5 Lastly, we use `chmod` to add read permissions to the file we just downloaded. 
  This explains `ca-certificates`. We both need to read and verify our keys.
```
##### Analysis
So, in conclusion, we want to **download a file from a specific url, into a specific location, and ensure it has at least read permissions**.  
Thankfully, Ansible has a module called [ansible.builtin.get_url](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/get_url_module.html) that does all of that for us.  

Line 4 runs `curl` with the 

- To install docker, reference the [docker apt instructions](https://docs.docker.com/engine/install/debian/#install-using-the-repositoryeee implement it using Ansible's [deb822_repository module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/deb822_repository_module.html)


- Use Ansible's [get_url_module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/get_url_module.html) to install both [kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/#install-kubectl-binary-with-curl-on-linux) and [k3d](https://github.com/k3d-io/k3d/releases) binaries using stable compatible versions to somewhere on PATH like `/usr/local/bin` 


- Use the [k3d config file](https://k3d.io/v5.8.3/usage/configfile/#all-options-example) to add the [ArgoCD Helm chart](https://github.com/argoproj/argo-helm) and the ArgoCD [Application](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/) manifests as volumes into [/var/lib/rancher/k3s/server/manifests](https://docs.k3s.io/installation/packaged-components) so k3s will automatically load them


- Configure the ArgoCD [Helm chart](https://docs.k3s.io/add-ons/helm) by referencing the [argo-cd chart documentation](https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd). Keep in mind that values in quotes means everything in the quotes is the name of the key itself.


- Configure Ingress just like in p2 for both argocd-server service and our app's service, if you want to use NodePort directly make sure the port (for docker/k3d) was configured earlier in the k3d config file. However, it is strongly recommended to use the load balancer
