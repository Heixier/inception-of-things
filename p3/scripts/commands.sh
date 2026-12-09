#!/bin/bash


#Need to convert these into a config file form
echo "-----Create cluster for argocd-----"
k3d cluster create argocdcluster

echo "-----Verify cluster is running-----"
kubectl get nodes

echo "-----Create argocd namespace-----"
kubectl create namespace argocd

echo "-----Create dev namespace-----"
kubectl create namespace dev

echo "-----Install ArgoCD into the cluster-----"
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "-----Check ArgoCD pods status-----"
kubectl get pods -n argocd

echo "-----Check nodes-----"
kubectl get nodes -A

#***Need to wait until pods have initialised***
echo "-----Start port forwarding of ArgoCD server-----"
kubectl port-forward svc/argocd-server -n argocd 8080:443
#nohup kubectl port-forward svc/argocd-server -n argocd 8080:443 >argocd-server.log 2>&1 &
#serverpid=$!
#echo "Port forwarding process with PID: $serverpid"

#echo "-----Login to ArgoCD-----"
#argocd admin initial-password -n argocd | head -1 | argocd login localhost:8080 --insecure --username admin

#echo "-----Create app-----"
#argocd app create guestbook --repo https://github.com/argoproj/argocd-example-apps.git --path guestbook --dest-server https://kubernetes.default.svc --dest-namespace dev
#***How to create app from docker???***

#echo "-----Sync and deploy the app-----"
#argocd app sync guestbook
#***Need to add autosync***

#echo "-----Check app deployment-----"
#kubectl get pods -n dev

#***Need to wait until pod running***
#echo "-----Start port forwarding of App server-----"
#kubectl port-forward svc/guestbook-ui -n dev 8888:443
#nohup kubectl port-forward svc/guestbook-ui -n dev 8888:443 >app.log 2>&1 &
#app-pid=$!
#echo "Port forwarding process with PID: $app-pid"

