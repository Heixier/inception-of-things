#!/bin/bash

get_dependencies () {
	sudo apt install -y curl
}

install () {
	local interface

	case "$1" in
		server)
			interface="$(ip -br a | awk '/192.168.56.110/ { print $1 }')"		
			curl -sfL https://get.k3s.io | K3S_TOKEN=42 INSTALL_K3S_EXEC="server --node-ip=192.168.56.110" bash -
			return 0
			;;
		agent)
			curl -sfL https://get.k3s.io | K3S_URL=https://192.168.56.110:6443 K3S_TOKEN=42 INSTALL_K3S_EXEC="--node-ip=192.168.56.111" bash -
			return 0
			;;
		*)
			return 1
			;;
	esac
}

main () {
	if ! get_dependencies; then
		printf "Failed to install dependencies!\n"
		return 1
	fi

	if [[ $# -eq 1 ]]; then
		if install "$1"; then
			exit 0
		fi
	fi
	printf "Invalid usage: expected either \"server\" or \"agent\" as argument\n"
	return 1
}

main "$@"
