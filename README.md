# Introduction
**This whole project is run inside a virtual machine, creating double-nested virtualisation environments with their own unique challenges.**  

It is centred around [Kubernetes](https://kubernetes.io/) ([k3s](https://k3s.io/)), [containerisation](https://www.docker.com/), and [virtualisation](https://www.virtualbox.org/).  
There are three separate goals in this project:  
## Goals
### **Part 1:** 
> Create a two-node K3s cluster consisting of one control plane node and one agent node, using Vagrant-provisioned virtual machines for each node.

### **Part 2:**  
> Run any 3 different web applications on a single k3s control plane node, inside a Vagrant-provisioned virtual machine.  

### **Part 3:**  
> Swapping Vagrant with k3d, set up ArgoCD to monitor a public repository and automatically update + deploy a simple application.  

### Tools
There are no tool restrictions in this project.  

#### Provisioning
[Ansible](https://github.com/ansible/ansible) was chosen for its idempotent, declarative, and minimal learning curve (provided sufficient fundamental knowledge).  

#### Virtualisation
Our primary virtual machine layer runs [Ubuntu 26.10](https://releases.ubuntu.com/stonking/) (via Virtualbox).  

The instructions here are compatible with similar Debian versions e.g. trixie, but not other distributions like CentOS, Arch, Rocky, Alpine, etc.

> ⚠️ When doing this project, you may encounter significant performance issues depending on your campus setup.  
> We encountered persistent crawling and crashing issues on our Ubuntu 22 host with a 20-thread Intel 12700 CPU and 16 GB of RAM especially for part 2.
> 
> One of the main reasons is because we were trying to run actual web applications found on (https://selfh.st/apps/).  
> While most people were already encountering performance bottlenecks even when deploying static nginx + index.html pages for all three applications,
> we wanted to deploy "real" applications we might enjoy and actually use one day. In fact, you might see [Glance](https://github.com/glanceapp/glance) show up in [my homelab](https://github.com/Heixier/lab) one day 😏.
> 
> Therefore, we decided to challenge ourselves.
>
> Here is what we found:    
> 
> * Allocating too much memory to Virtualbox can increase the risk of crashing, as with too many cores.
> * It is possible for a container inside a virtual machine inside a virtual machine to crash the host. Monitoring the host, I found one thread (from its nested VirtualBox instance), pegged at 100% load, jumping around physical cores (kernel scheduler).
>   Perhaps this chaotic heavy workload eventually caused a critical error in the host itself.
> * In the VirtualBox crash logs, I saw issues related to nested paging, where memory addresses going through two layers of translation to get to the physical layer seem to cause race condition crashes.
> * I also found issues related to paravirtualisation (Guru Meditation errors) and disabling it seems to have helped stability at the cost of slower but still acceptable deployment time.
> * Neither of the above VirtualBox changes were made on the host VirtualBox layer as the performance impact and loss of features made it difficult to use.
>
> With these tweaks, the system became more stable than the maximum passing benchmark for our [dining philosophers](https://github.com/Heixier/philo) project (another very resource-heavy project), even with active use.
> However, double nested virtualisation is rarely 100% stable, especially on consumer hardware; even my 13700K at home had similar difficulties, and this project is no exception.  

# Part 1 (Vagrant k3s cluster)
> Create a two-node K3s cluster consisting of one control plane node and one agent node, using Vagrant-provisioned virtual machines for each node.

## Vagrant
To get started with Vagrant to create virtual machines, we will need to [install](https://developer.hashicorp.com/vagrant/tutorials/get-started/install) it, as well as a [virtualisation provider](https://developer.hashicorp.com/vagrant/docs/providers) of choice. For us, we have chosen to use VirtualBox.

## Configuration
In order to specify how the virtual machine should be configured, we can either use [CLI commands](https://developer.hashicorp.com/vagrant/docs/cli) or do it declaratively using a [vagrantfile](https://developer.hashicorp.com/vagrant/docs/vagrantfile).

### Vagrantfile 
A vagrantfile is preferred for clarity and reproducibility of set up options. Some things that we will need to specify are the [boxes](https://developer.hashicorp.com/vagrant/docs/boxes), [network](https://developer.hashicorp.com/vagrant/docs/networking), [virtualisation provider](https://developer.hashicorp.com/vagrant/docs/providers), and further configuration options using [provisioning](https://developer.hashicorp.com/vagrant/docs/provisioning).
For this project, we have chosen to use [Ansible](https://developer.hashicorp.com/vagrant/docs/provisioning/ansible) for provisioning.
Since we need to create a server node and an agent node, we will require 2 virtual machines with 1 vagrantfile, referring to [this](https://developer.hashicorp.com/vagrant/docs/multi-machine).

### k3s
Now that the virtual machines have been set up, we can install [k3s](https://docs.k3s.io/) by referring to the [configuration options](https://docs.k3s.io/installation/configuration), noting the differences between options for the [server](https://docs.k3s.io/cli/server) vs the [agent](https://docs.k3s.io/cli/agent).

# Part 2 (k3d apps)
> Run any 3 different web applications on a single k3s control plane node, inside a Vagrant-provisioned virtual machine.  
## Vagrantfile
This time, we only need one server (control plane) so we can lose the agent node.  
We will use the same Debian (trixie) Vagrant Box as before.  

```
Vagrant.configure("2") do |config|
  config.vm.box = "cloud-image/debian-13"
  config.vm.boot_timeout = 500
  
  config.vm.define "rsiahS" do |server|
    server.vm.hostname = "rsiahS"
    server.vm.network "private_network", ip: "192.168.56.110"
    server.vm.network "forwarded_port", guest: 22, host: 4242
    server.vm.provider "virtualbox" do |v|
      v.name = "rsiahS"
      v.cpus = 2
      v.memory = 4096
      v.customize ["modifyvm", :id, "--ioapic", "on"]
      v.customize ["modifyvm", :id, "--nestedpaging", "off"]
      v.customize ["modifyvm", :id, "--paravirtprovider", "none"]
    end
    server.vm.provision "ansible" do https://docs.k3s.io/cli/agent|ansible|
      ansible.playbook = "./scripts/site.yml"
      ansible.tags = ["full"]
      ansible.config_file = "./scripts/ansible.cfg"
    end
  end
end
```
### Configuration
#### Boot timeout
I found it necessary to increase the default boot timeout setting. Running Vagrant inside our Virtualbox environment reduced download and deploy speeds for the virtual environment, which was causing timeouts.
#### SSH port
Changing the SSH port is just for fun, I like the number 4242 when doing 42 projects. 42 is a nice number. 
#### Provider
Initially, I tried tried libvirt to see if it would eliminate the issues we encountered with Virtualbox. However, instead, I encountered even more significant performance issues (also required a [separate install](https://github.com/vagrant-libvirt/vagrant-libvirt)).  

Therefore, I went back to Virtualbox and trying to optimise it instead. 

> :bulb: The most significant setting here is the ``--ioapic`` toggle.
>   
> It came disabled in the Debian Box we chose (the project requires us to use the latest available at the time, and the [Vagrant Registry is being deprecated](https://developer.hashicorp.com/hcp/docs/vagrant/hcp-vagrant-eol), so we didn't have many options left at the time of wriitng).
> 
> This means we could not get multi-core performance without this toggle, which slowed our control plane nodes to an absolute crawl as they require at least 2 cores to function properly.

### Applications
These are the three applications we chose after narrowing down our original list, demonstrating performance, functionality, and usefulness.
<table>
	<tr>
		<th>
			Name
		</th>
		<th>
			Description
		</th>
	</tr>
	<tr>
		<td>
			<p>
				<a href="https://hub.docker.com/layers/glanceapp/glance/latest/"><img height="30" src="https://img.shields.io/badge/glance-black?style=for-the-badge&logo=glance&logoColor=%23D9C38C&labelColor=black"></a>
			</p>
		</td>
		<td>
			<p>
				Dashboard with widgets, telemetry, and feeds.
			</p>	
		</td>
	</tr>
	<tr>
		<td>
			<p>
				<a href="https://hub.docker.com/r/excalidraw/excalidraw"><img height="30" src="https://img.shields.io/badge/excalidraw-black?style=for-the-badge&logo=excalidraw&logoColor=%236965DB&labelColor=black"></a>
			</p>
		</td>
		<td>
			<p>
				Whiteboard for drawing and sketching
			</p>
		</td>
	</tr>
	<tr>
		<td>
			<p>
				<a href="https://hub.docker.com/r/neosmemo/memos"><img height="30" src="https://img.shields.io/badge/memos-black?style=for-the-badge&logoColor=%236965DB&labelColor=black"></a>
			</p>
		</td>
		<td>
			<p>
				Note-taking app
			</p>
		</td>
	</tr>
</table>  

As before, Ansible is used for provisioning the Vagrant boxes.  
All Kubernetes manifests are declared in-line, using the Ansible [kubernetes.core.k8s](https://docs.ansible.com/projects/ansible/latest/collections/kubernetes/core/k8s_module.html) module.  

In the next part, we will switch to using standalone manifests and leverage the automatic manifest deployment feature of k3s.

# Part 3 (ArgoCD in k3d)
> Swapping Vagrant with k3d, set up ArgoCD to monitor a public repository and automatically update + deploy a simple application.  
#### Public manifest repository
This is the public repository ArgoCD will be tracking manifests from:  

[![rsiah](https://img.shields.io/badge/github-rsiah-%23007fff?logo=github)](https://github.com/Heixier/rsiah)  
## Necessary packages

According to the pdf, we need to `"write a script to install all the necessary packages and tools during your defense"`.  
<details>
	<Summary>Note on <b>git</b></Summary>
	<br>
	<ul>
		<li>The <b>git</b> package will still need to be manually installed beforehand, as it does not come with current standard Ubuntu installs, and you need a way to get the install script on the system somehow or another.<br></li>
		<li>You can bring a portable storage device with the script + git install step in order to bootstrap the system, but how do you <i>automatically</i> install such a thing without some kind of mechanical contraption?<br></li>
		<li>You could also create a VirtualBox image with git pre-installed, that way you can start with git, but at that point you might as well also pre-install the entire project. The only thing stopping you would be some kind of moral boundary or self-imposed principle whether from you or your evaluator.<br></li>
		<li>Therefore, the choice for this project is to <b>manually run <code>sudo apt install git</code></b>, because regardless of how you do it, git needs to be installed in order to even clone the repository for the evaluation, meaning git is outside of the project's scope.</li>
	</ul>
</details>

We know we need (obviously) [**k3d**](https://k3d.io/stable/#requirements), which requires [**docker**](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository).  

Then, in order to interact with our cluster, we need [**kubectl**](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/).  
For provisioning, we will use [**ansible**](https://docs.ansible.com/projects/ansible/latest/installation_guide/intro_installation.html#selecting-an-ansible-package-and-version-to-install).  

> Optionally, you can install [**ArgoCD CLI**](https://argo-cd.readthedocs.io/en/stable/cli_installation/) to control the ArgoCD server from the CLI, if you prefer, but it was not necessary in my case.

## Bootstrap
### [![Ansible](https://img.shields.io/badge/ansible-installation-grey?style=for-the-badge&logo=ansible&logoColor=%23EE0000&labelColor=black)](https://docs.ansible.com/projects/ansible/latest/installation_guide/intro_installation.html#selecting-an-ansible-package-and-version-to-install)
We need to bootstrap Ansible in order to continue with the rest of our provisioning, and for that we can write a small Bash script to first install Ansible before running our playbook. 
```bash
#!/bin/bash

SCRIPT_DIR="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 || exit; pwd -P)"w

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

## Installing the rest
Now that Ansible is installed, we can use it to configure and install everything else we need. For the first example, I will break down every step in order to demonstrate how I think about the process.

### [![Docker](https://img.shields.io/badge/docker-installation-grey?style=for-the-badge&logo=docker&logoColor=%236172FF&labelColor=black)](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository)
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

#### First half
Let's take a look at the first half:
```
1. sudo apt update  

2. sudo apt install ca-certificates curl  

3. sudo install -m 0755 -d /etc/apt/keyrings  

4. sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc   

5. sudo chmod a+r /etc/apt/keyrings/docker.asc  
```
In order to decide what we need, we should investigate each line to see what we're trying to do first:  
```
1. This first part wants to update our package repository. Why?   

2. I see, it's because we want to install the latest ca-certificate and `curl` packages. But what do we need them for?  

3. Before that, we ensure that the folder /etc/apt/keyrings exists with the proper permissions. Why?  
   By the way, if a directory does not have execute permissions, you cannot cd into it without being root.
   The more you know~

4. Now we use `curl` to download a file from https://download.docker.com/linux/ubuntu/gpg.  
   The `-o` flag indicates a specific destination for the output, and that destination is in... /etc/apt/keyrings!  
   That explains both step 2 and 3:  
   We need a way to download files from the internet, and we need to ensure the destination folder exists.

5. Lastly, we use `chmod` to add read permissions to the file we just downloaded. 
   This explains `ca-certificates`. We both need to read and verify our keys.
```
> :bulb: In conclusion, we want to **download a file from a specific url, into a specific location, and ensure it has at least write permissions**.  
> We find that the Ansible [ansible.builtin.get_url](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/get_url_module.html) module does exactly that. Just remember it for now, we'll get to it later.

#### Second half
So now we have a file on our system, and we know it is a key, but how and where is it used? Let's take a look at the next half:
```
1. sudo tee /etc/apt/sources.list.d/docker.sources <<EOF  

2. Types: deb  

3. URIs: https://download.docker.com/linux/ubuntu  

4. Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")  

5. Components: stable  

6. Architectures: $(dpkg --print-architecture)  

7. Signed-By: /etc/apt/keyrings/docker.asc  

8 EOF
```
If you are familiar with modern Ubuntu/Debian distributions, the contents in this heredoc should strike you quite familiar: it's the [deb822 repository](https://repolib.readthedocs.io/en/latest/deb822-format.html) format!  
Let's see how we configure it:
```
1. It seems like we're trying to create/write to a file at /etc/apt/sources.list.d/docker.sources using tee and a heredoc. 
   This should be where our repository file will sit. We also see that the name is "docker" with the .sources extension.

2. It's a standard deb package type, nothing to write home about.  

3. This specifies the URL of the repository at https://download.docker.com/linux/ubuntu. 
   By the way, you can just paste the link into your browser to see what's inside.  
   We also see that it is inside the subdirectory [..]/linux/ubuntu.
   If you reference the docs, you will find other subdirectories, like [..]/linux/debian.  
   Make sure you use the right one!

4. Looks pretty complex, let's take it one command at a time.
   It seems like whatever we are looking for is inside the /etc/os-release file.  
   We also want to get the value from UBUNTU_CODENAME (or VERSION_CODENAME if UBUNTU_CODENAME is not defined). 
   Looking at my /etc/os-release file on Ubuntu 26.10, both values are set to "stonking". 
   So, all we're trying to do is get our version codename, e.g. for Debian you might get something like "trixie" instead.

5. Target the stable version, again, nothing to write home about.

6. Again, when in doubt, try the command yourself. In my case, I am on an amd64 (Intel 13700K) platform. 
   This prints our CPU architecture, if you are on a Mac you might get something like arm64 instead.

7. The key location seems familiar... this is where we would have installed the key in the previous half!
   So all we need is for this to point to the key, wherever it is.

8. That's just the end of our heredoc, and all the information we need.
```
> :bulb: In conclusion, we want to **create a deb822 sources file and fill in the correct parameters for docker's package repository**.  
> For that, we can use the very *apt*ly-named Ansible [ansible.builtin.deb822_repository](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/deb822_repository_module.html) module to ensure the file exists and is correct.

#### Solution
Summary:

1. We download a key and install it at specific location
2. We create a deb822 sources file and point its "Signed-By" section to the location of that key we installed

Alright, let's start with the first step, remember we can use [ansible.builtin.get_url](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/get_url_module.html):
> :warning: Don't follow along just yet, you'll see why later!
> Remember, after ensuring the target directory exists, we need to  
> **1. download a file from a specific url,  
> 2. into a specific location,  
> 3. and ensure it has at least write permissions**  
```
- name: apt | Ensure keyrings directory exists
  ansible.builtin.file:
    path: /etc/apt/keyrings  # Specify the directory's path
    state: directory  # Ensure the directory exists
    mode: '0755'  # Ensure the correct permissions provided to us
  become: true  # /etc/apt is typically owned by root; this gives us privilege escalation

- name: apt | Ensure docker repository's key is in the correct location
  ansible.builtin.get_url:
    url: https://download.docker.com/linux/ubuntu/gpg  # 1. Specify the URL
    dest: /etc/apt/keyrings/docker.asc  # 2. Specify download location
    mode: '0644'  # 3. Ensure it has at least write permissions
  become: true
```

Now, for the next step, we will need to match our parameters with the instructions from docker. All you need to do is match line by line:
```
- name: deb | Ensure docker repo source is configured
  ansible.builtin.deb822_repository:
    name: docker  # We get this from the docker.sources filename
    types: deb  
    uris: "https://download.docker.com/linux/{{ ansible_facts['distribution'] | lower }}"  # Specify the distribution
    suites: "{{ ansible_facts['distribution_release'] }}"  # Version codename
    components: stable
    architectures: amd64  # If you prefer to use Ansible facts, you can use vars to map 'x86_64' to 'amd64'
    signed_by: /etc/apt/keyrings/docker.asc  # The absolute path to our key
  become: true
```
> :bulb: Ansible can [automatically gather facts](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_vars_facts.html) about the target environment.  
> It is often more flexible and readable than in-line Bash scripts, and I recommend trying to use it whenever possible.

> :exclamation: All that said, there is something we should draw our attention to:  
> If we look at the [ansible.builtin.deb822_repository](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/deb822_repository_module.html) module, we see something very incredible in the `signed_by` parameter's description:
> 
> "Either a **URL** to a GPG key, absolute path to a keyring file, one or more fingerprints of keys either in the trusted.gpg keyring or in the keyrings in the trusted.gpg.d/ directory, or an ASCII armored GPG public key block."

Hold on, did it say you could **use a URL** instead of an absolute path? That means we don't need the first part (downloading the key) at all (what a waste of time)! We just need one module:

```
- name: deb | Ensure docker repo source is configured
  ansible.builtin.deb822_repository:
    name: docker <- we get this from the docker.sources filename
    types: deb
    uris: "https://download.docker.com/linux/{{ ansible_facts['distribution'] | lower }}"
    suites: "{{ ansible_facts['distribution_release'] }}"
    components: stable
    architectures: amd64
    signed_by: "https://download.docker.com/linux/{{ ansible_facts['distribution'] | lower }}/gpg"  # Direct URL!
  become: true
```
That's all we need for docker, now we can move on to the rest of our dependencies.  
I won't go into as much detail for the rest, as the thought process is largely the same.
### [![kubectl and k3d](https://img.shields.io/badge/kubectl%20%7C%20k3d-Installation-grey?style=for-the-badge&logo=kubernetes&logoColor=%23326CE5&labelColor=black)](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/)
The easiest way to install these programs is to download their binaries directly. Remember which Ansible module is used to download files? 
Anyway, how do we know what the latest version to download is?

Look carefully at the [kubectl binary installation instructions](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/#install-kubectl-binary-with-curl-on-linux) and the [k3d installation instructions](https://k3d.io/stable/#installation).  
Do you see where the script gets the version number? Can we also get that same information?
> :bulb: You are free to hardcode the version numbers if you want, unless your project drags on for years, it is unlikely you will run into any issues.
>   
> However, for those who are curious, I recommend trying to replicate the install scripts
>   
> **Hint** You can use the Ansible [ansible.builtin.uri](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/uri_module.html) module to directly [register](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_variables.html#registering-variables) variables from links.

<details>
	<summary><b>SOLUTION SPOILER</b></summary>
	<ol>
		<li>
			<p>
				The first one is very easy, the command is <code> curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"</code><br>
				We see a curl command where the version string should be. Running the command gives us the latest version string.  
			</p>
		</li>
		<li>
			<p>
				This second one, however, is quite a bit more tricky. It does not provide us with a direct command. Rather, it runs a script from the internet.<br>
				First, we need to see what the script is doing, a simple curl command or opening it in a browser will let us see the script.<br>
				From there, we try and find how it fetches the latest version number.<br>
				You should find a function like this:
				<pre><code> 
# checkLatestVersion grabs the latest version string from the releases
checkLatestVersion() {
  local latest_release_url="$REPO_URL/releases/latest"
  if type "curl" > /dev/null; then
    TAG=$(scurl -Ls -o /dev/null -w %{url_effective} $latest_release_url | grep -oE "[^/]+$" )
  elif type "wget" > /dev/null; then
    TAG=$(wget $latest_release_url --server-response -O /dev/null 2>&1 | awk '/^\s*Location: /{DEST=$2} END{ print DEST}' | grep -oE "[^/]+$")
  fi
  if [[ "$DEBUG" == "true" ]]; then
    echo "Resolved latest tag: <$TAG>" >&2
  fi
  if [[ "$TAG" == "latest" ]]; then
    echo "Failed to get the latest version for $REPO_URL"
    exit 1
  fi
}
				</pre></code>
				Of course, not all the information you need is in this code snippet, in order to fill in all the variables, you will need to look at the rest of the script.<br>
				I will leave this as an exercise for the reader, if you have gotten this far, I believe you can figure it out 😏<br>
				<b>Hint:</b> Take note of any redirects when you navigate to the latest release url.<br>
				<b>Hintt:</b> Play around with the uri module to see what information it registers.<br>
				<b>Hinttt:</b> Try and see what methods and filters you can use on Ansible variables.
			</p>
		</li>
	</ol>
</details>

> ⚠️ If you give up, you can take a look at [my solution](https://github.com/Heixier/inception-of-things/blob/main/p3/scripts/roles/deps/tasks/main.yml), but the solution is probably a lot shorter and simpler than you would expect, so please keep trying!

### k3d config

We also need to create a [k3d config file](https://k3d.io/v5.8.3/usage/configfile/#all-options-example)—basically a glorified Dockerfile. Remember that k3d is just a docker wrapper for k3s, and k3d configuration is mostly docker configuration.  

Take the parameters you need, [this is what I wrote](https://github.com/Heixier/inception-of-things/blob/main/p3/scripts/roles/k3d/templates/k3d-config.yml.j2), however you are free to customise yours however you want.  

I would prefer using volume mounts instead of listing each file one by one. I tried it before, and it was incredibly messy. Also, make sure you open the ports you need!  
It's up to you to decide how many servers and agents you want to run, but you really only need one server (control plane).  

### [![ArgoCD](https://img.shields.io/badge/argocd-installation-grey?style=for-the-badge&logo=argo&logoColor=%23EF7B4D&labelColor=black)](https://github.com/argoproj/argo-helm)
With the power of [Helm](https://docs.k3s.io/add-ons/helm), we can easily install ArgoCD server using the official, community-maintained [ArgoCD Helm chart](https://github.com/argoproj/argo-helm).

We have finally reached the easy(?) part: dumping manifests into [/var/lib/rancher/k3s/server/manifests](https://docs.k3s.io/installation/packaged-components). k3s automatically loads any manifests it finds in this directory, so all we need to do is place our manifests in that location 😄  

First, we throw in our ArgoCD [Helm chart](https://docs.k3s.io/add-ons/helm) by using the [argo-cd chart documentation](https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd). Keep in mind that values in quotes means everything in the quotes is the name of the key itself.  
> :warning: It is dangerous to read the ArgoCD Helm Chart docs alone, [take this](https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd#setting-the-initial-admin-password-via-argo-cd-application-cr).

Next, we throw in our ArgoCD [Application](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/). Remember to reference the k3s [HelmChart documentation and examples](https://docs.k3s.io/add-ons/helm)!

To keep things consistent, since the alternative we were given is "*creating our own image*", we will use the provided [playground](https://hub.docker.com/r/wil42/playground) on Docker Hub for our Application.  

From here, you can either directly expose the ArgoCD server via a [NodePort service](https://kubernetes.io/docs/concepts/services-networking/service/#type-nodeport) or, the actual recommended way, route everything through Traefik.  
Otherwise, you might as well just disable Traefik in k3d config to save resources, not to mention exposing multiple ports instead of letting Traefik not only proxy but load balance for you (if you had more than one replica).

> ❕ Make sure your Docker (k3d) port configuration is correct. You still remember how to `docker ps` right? 

### [![Optional HTTPS](https://img.shields.io/badge/(optional)%20HTTPS-installation-grey?style=for-the-badge&logo=traefikproxy&logoColor=%2324A1C1&labelColor=black)](https://github.com/traefik/traefik-helm-chart/blob/master/EXAMPLES.md#redirect-permanently-traffic-from-http-to-https)
You can also automatically redirect all HTTP to HTTPS traffic, just like we did in part 2.  
> :warning: The [Traefik doc](https://doc.traefik.io/traefik-hub/api-gateway/expose/middleware/redirect) is extremely outdated, and you should refer to [Traefik Helm Chart GitHub](https://github.com/traefik/traefik-helm-chart/blob/master/EXAMPLES.md#redirect-permanently-traffic-from-http-to-https) instead.

Don't forget to use [HelmChartConfig](https://docs.k3s.io/add-ons/helm#customizing-packaged-components-with-helmchartconfig) as Traefik is a pre-packaged component.
