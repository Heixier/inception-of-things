#!/bin/bash

echo "-----Downloading latest argocd installation files using curl-----"
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64

echo "-----Installing argocd from downloaded files-----"
sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd

echo "-----Removing downloaded files-----"
rm argocd-linux-amd64

echo "-----Checking installed version details-----"
argocd version
