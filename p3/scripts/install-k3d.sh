#!/bin/bash

echo "-----Installing k3d using curl-----"
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

echo "-----Checking k3d version-----"
k3d --version
