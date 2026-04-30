# 🚀 App-of-Apps-k8s — GitOps Platform on Kubernetes
This repository contains a **GitOps** configuration for automatically deploying a monitoring and automation platform on **Kubernetes** using **Argo CD** and the **App of Apps** pattern.

---

## 📦 Components Deployed

| Component    | Purpose                                   | Manifest Type        |
| ------------ | ----------------------------------------- | -------------------- |
| **PostgreSQL** | Relational database                       | Raw Deployment + PVC |
| **n8n**        | Workflow automation platform              | Helm chart           |
| **Grafana**    | Metrics visualization and dashboards      | Helm chart           |
| **Prometheus** | Metrics collection and storage            | Helm chart           |  source:


## 🧠 How It Works: App of Apps
    repoURL: https://github.com/snegzok/App-of-Apps-k8s.git
    targetRevision: main
    path: argocd-apps          # 👈 Argo CD will scan ALL files in this folder


🚀 Quick Start
Prerequisites
Kubernetes cluster (Minikube, Kind, K3s, or any other)

kubectl configured to point to your cluster

curl for installing utilities

Install Argo CD
bash
# Clone the repository
```bash

git clone https://github.com/snegzok/App-of-Apps-k8s.git
cd App-of-Apps-k8s
```
# Run the Argo CD installation script
```bash
chmod +x scripts/argocd-local.sh
./scripts/argocd-local.sh
The script automatically:
```
Installs Argo CD into the cluster

Installs the Argo CD CLI

Changes the password to admin

Sets up port-forwarding to localhost:8080

Данный репозиторий представляет собой **GitOps**
конфигурацию для автоматического развертывания платформы
мониторинга и автоматизации в **Kubernetes** с использованием **Argo CD** 
и паттерна **App of Apps**.

