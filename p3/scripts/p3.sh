#!/bin/bash

# Pls source this script so it doesn't exec into a child process pls thx
SCRIPT_DIR="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 || exit; pwd -P)"

ensure_ansible_is_installed () {
	if ! command -v ansible-playbook >/dev/null ; then
		sudo apt update
		sudo apt install ansible -y
	fi
}

main () {
	# Bit of a farce, since we couldn't have gotten here without Ansible
	if ! ensure_ansible_is_installed; then
		printf "Error installing Ansible somehow\n"
		return 1
	fi
	
	# Run the playbook
	sudo ansible-playbook "$SCRIPT_DIR/site.yml" --tags=all
	exec newgrp docker
}

main
