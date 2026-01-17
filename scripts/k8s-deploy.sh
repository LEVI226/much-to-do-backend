#!/bin/bash
# ==============================================
# Kubernetes Deployment Script for MuchToDo
# ==============================================
# This script deploys the MuchToDo application to a Kind cluster

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME="${CLUSTER_NAME:-muchtodo}"
IMAGE_NAME="${IMAGE_NAME:-muchtodo-backend}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
NAMESPACE="muchtodo"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
K8S_DIR="$PROJECT_ROOT/kubernetes"

echo -e "${YELLOW}===============================================${NC}"
echo -e "${YELLOW}  MuchToDo Kubernetes Deployment${NC}"
echo -e "${YELLOW}===============================================${NC}"

# Function to check if Kind cluster exists
cluster_exists() {
    kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"
}

# Function to wait for deployment
wait_for_deployment() {
    local deployment=$1
    local namespace=$2
    echo -e "${BLUE}Waiting for deployment ${deployment} to be ready...${NC}"
    kubectl rollout status deployment/${deployment} -n ${namespace} --timeout=120s
}

# Step 1: Check/Create Kind cluster
echo -e "\n${GREEN}Step 1: Checking Kind cluster...${NC}"
if cluster_exists; then
    echo -e "Kind cluster '${CLUSTER_NAME}' already exists."
else
    echo -e "Creating Kind cluster '${CLUSTER_NAME}'..."
    
    # Create cluster with port mappings for NodePort and Ingress
    cat <<EOF | kind create cluster --name ${CLUSTER_NAME} --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    kubePortMapping:
      - containerPort: 30080
        hostPort: 30080
        protocol: TCP
    extraPortMappings:
      - containerPort: 80
        hostPort: 80
        protocol: TCP
      - containerPort: 443
        hostPort: 443
        protocol: TCP
EOF
    echo -e "${GREEN}Kind cluster created successfully.${NC}"
fi

# Step 2: Build Docker image
echo -e "\n${GREEN}Step 2: Building Docker image...${NC}"
cd "$PROJECT_ROOT"
docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" -f Dockerfile .

# Step 3: Load image into Kind
echo -e "\n${GREEN}Step 3: Loading image into Kind cluster...${NC}"
kind load docker-image "${IMAGE_NAME}:${IMAGE_TAG}" --name ${CLUSTER_NAME}

# Step 4: Apply Kubernetes manifests
echo -e "\n${GREEN}Step 4: Applying Kubernetes manifests...${NC}"

# Apply in order: namespace -> secrets/configmaps -> pvc -> deployments -> services -> ingress
echo -e "${BLUE}Creating namespace...${NC}"
kubectl apply -f "$K8S_DIR/namespace.yaml"

echo -e "${BLUE}Creating MongoDB resources...${NC}"
kubectl apply -f "$K8S_DIR/mongodb/mongodb-secret.yaml"
kubectl apply -f "$K8S_DIR/mongodb/mongodb-configmap.yaml"
kubectl apply -f "$K8S_DIR/mongodb/mongodb-pvc.yaml"
kubectl apply -f "$K8S_DIR/mongodb/mongodb-deployment.yaml"
kubectl apply -f "$K8S_DIR/mongodb/mongodb-service.yaml"

# Wait for MongoDB to be ready before deploying backend
wait_for_deployment "mongodb" "$NAMESPACE"

echo -e "${BLUE}Creating Backend resources...${NC}"
kubectl apply -f "$K8S_DIR/backend/backend-secret.yaml"
kubectl apply -f "$K8S_DIR/backend/backend-configmap.yaml"
kubectl apply -f "$K8S_DIR/backend/backend-deployment.yaml"
kubectl apply -f "$K8S_DIR/backend/backend-service.yaml"

# Wait for Backend to be ready
wait_for_deployment "backend" "$NAMESPACE"

echo -e "${BLUE}Creating Ingress...${NC}"
kubectl apply -f "$K8S_DIR/ingress.yaml"

# Step 5: Display status
echo -e "\n${GREEN}Step 5: Deployment Status${NC}"
echo -e "\n${BLUE}Pods:${NC}"
kubectl get pods -n $NAMESPACE

echo -e "\n${BLUE}Services:${NC}"
kubectl get services -n $NAMESPACE

echo -e "\n${BLUE}Ingress:${NC}"
kubectl get ingress -n $NAMESPACE 2>/dev/null || echo "No ingress controller installed"

echo -e "\n${GREEN}===============================================${NC}"
echo -e "${GREEN}  Deployment Complete!${NC}"
echo -e "${GREEN}===============================================${NC}"
echo -e "\n${YELLOW}Access the application:${NC}"
echo -e "  NodePort:     http://localhost:30080"
echo -e "  Health Check: http://localhost:30080/health"
echo -e "  Swagger:      http://localhost:30080/swagger/index.html"
echo -e "\n${YELLOW}Useful commands:${NC}"
echo -e "  kubectl get pods -n $NAMESPACE"
echo -e "  kubectl logs -f deployment/backend -n $NAMESPACE"
echo -e "  kubectl port-forward svc/backend 8080:8080 -n $NAMESPACE"
