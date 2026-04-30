#!/bin/bash
# bootstrap-cluster.sh

set -e  # остановка при ошибке
set -u  # ошибка при неопределённой переменной

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

install_helm() {
    echo -e "${YELLOW}📦 Установка Helm...${NC}"
    
    if command -v helm &>/dev/null; then
        echo -e "${GREEN}✅ Helm уже установлен${NC}"
        return 0
    fi
    
    curl -fsSL -o /tmp/get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
    chmod +x /tmp/get_helm.sh
    sudo /tmp/get_helm.sh
    rm -f /tmp/get_helm.sh
    echo -e "${GREEN}✅ Helm установлен${NC}"
}
install_helm



#echo -e  "${GREEN}📦 Начинаю установку Argocd.${NC}"
#helm upgrade --install argocd argo/argo-cd \
#  --namespace argocd \
#  --create-namespace \
#  --set server.service.type=NodePort \
#  --set global.image.tag=v2.14.6 > /dev/null
#echo -e  "${GREEN}📦 Argocd установлен.${NC}"
# Переменная для токена Git. Должна быть определена в окружении.
# Можно передать при запуске: GITHUB_TOKEN="..." ./bootstrap-cluster.sh
# Или задать здесь (НЕБЕЗОПАСНО для продакшена!):
#GITHUB_TOKEN="YOUR TOKEN"

# ============================================
# 0. Проверка обязательной переменной
# ============================================
#if [ -z "${GITHUB_TOKEN:-}" ]; then
#    echo -e "${RED}❌ Ошибка: переменная GITLAB_TOKEN не задана.${NC}"
#    echo "Запустите скрипт так: GITHUB_TOKEN='ghp_...' ./bootstrap-cluster.sh"
#    exit 1
#fi

# ============================================
# 1. Установка Argo CD CLI
# ============================================
# Функция для отображения прогресса

echo -e "${GREEN}📦 Начинаю установку Argo CD CLI...${NC}"

ARCH=$(uname -m | sed 's/x86_64/amd64/; s/aarch64/arm64/; s/arm64/arm64/')
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
URL="https://github.com/argoproj/argo-cd/releases/latest/download/argocd-${OS}-${ARCH}"

echo -e "${YELLOW}⏳ Скачивание Argo CD CLI из $URL...${NC}"

#Без подавления вывода (!)
curl -L -o /tmp/argocd "$URL"

echo -e "${YELLOW}⏳ Установка Argo CD CLI...${NC}"
sudo install -m 755 /tmp/argocd /usr/local/bin/argocd
rm -f /tmp/argocd
echo -e "${GREEN}✅ Argo CD CLI установлен${NC}"
argocd version --client | head -1

echo -e "${GREEN}🚀 Начинаю bootstrap Kubernetes кластера${NC}"
echo -e "${YELLOW}⏳ Финальная проверка ресурсов...${NC}"

# Ждем именно ConfigMap, так как на нем падает CLI
until kubectl get configmap argocd-cm -n argocd &> /dev/null; do
  echo -n "."
  sleep 2
done

# Дополнительная микро-пауза, чтобы API "прожевало" данные
sleep 5

echo -e "\n${GREEN}✅ Все ресурсы найдены. Начинаю bootstrap...${NC}"


# ============================================
# 4. Настройка Argo CD после установки
# ============================================

# Получаем пароль
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
kubectl port-forward svc/argocd-server -n argocd 8080:443 &
PF_PID=$!
sleep 5
echo -e "${GREEN}Логинимся в ArgoCD${NC}"
argocd login localhost:8080 \
  --username admin \
  --password "$ARGOCD_PASSWORD" \
  --insecure
echo -e "${GREEN}аутетинфикация пройдена${NC}"
# Добавляем репозиторий с манифестами
argocd repo add https://github.com/snegzok/App-of-Apps-k8s.git \
  --username snegzok \
#  --password "$GITHUB_TOKEN" \
  --insecure-skip-server-verification \
#  --force-http-basic-auth
echo -e "${GREEN}репозиторий добавлен${NC}"
# ⭐⭐⭐ ПРИМЕНЯЕМ APP-OF-APPS (исправлено) ⭐⭐⭐
# Теперь файл нужно применить через `kubectl`, но так как у нас уже есть CLI,
# сделаем это надёжнее: скопируем манифест в нужное место и применим его.
kubectl apply -f - << EOF
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: app-of-apps
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/snegzok/App-of-Apps-k8s.git
    targetRevision: main
    path: argocd-apps
  destination:
    server: https://kubernetes.default.svc
    namespace: argocd
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
EOF
# ============================================

echo -e "${GREEN}✅ Готово!${NC}"


# ============================================
# 1. Установка cert-manager
# ============================================
echo -e "${GREEN}  Установка cert-manager📢...${NC}"
helm upgrade --install cert-manager oci://quay.io/jetstack/charts/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --version v1.19.2 \
  --set crds.enabled=false



# ============================================
# 2. Установка Traefik (Ingress Controller)
# ============================================
echo -e "${GREEN}Установка Traefik✈️...${NC}"
    

    helm repo add traefik https://traefik.github.io/charts >/dev/null
    helm repo update 2>/dev/null || true
    
    helm install traefik traefik/traefik \
      --namespace traefik --create-namespace \
      --set service.type=NodePort

echo -e "${GREEN}Установка завершена 🎈🎈🎈${NC}"


