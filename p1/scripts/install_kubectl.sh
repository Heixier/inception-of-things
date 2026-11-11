#!/bin/bash

install () {
	case "$1" in
		server)
			curl -sfL https://get.k3s.io | K3S_TOKEN=42 bash -
			return 0
			;;
		agent)
			curl -sfL https://get.k3s.io | K3S_URL=https://192.168.56.110:6443 K3S_TOKEN=42 bash -
			return 0
			;;
		*)
			return 1
			;;
	esac
}

main () {
	if [[ $# -eq 1 ]]; then
		if install "$1"; then
			exit 0
		fi
	fi
	printf "Invalid usage: expected either \"server\" or \"agent\" as argument\n"
	return 1
}

main "$@"
