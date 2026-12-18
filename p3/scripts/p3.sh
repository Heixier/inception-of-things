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
		printf "Error installing Ansible somehow\n"
		return 1
	fi
	
	# Run the playbook
	# Every user has a different password at the moment, so we'll need to prompt
	# In future we may consider a username to password mapping via Ansible Vault
	printf "Enter sudo password below.\n"
	ansible-playbook -K "$SCRIPT_DIR/site.yml" --tags=all

	# Run newgrp docker yourself; sourcing the script and running this with exec means errors 1HKO us
}

main
