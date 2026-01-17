#!/bin/bash
# ==============================================
# Kubernetes Cleanup Script for MuchToDo
# ==============================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME="${CLUSTER_NAME:-muchtodo}"
NAMESPACE="muchtodo"

echo -e "${YELLOW}===============================================${NC}"
echo -e "${YELLOW}  MuchToDo Kubernetes Cleanup${NC}"
echo -e "${YELLOW}===============================================${NC}"

# Parse arguments
DELETE_CLUSTER="${1:-}"

# Function to check if Kind cluster exists
cluster_exists() {
    kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"
}

# Delete namespace and all resources
echo -e "\n${GREEN}Deleting namespace and all resources...${NC}"
if kubectl get namespace $NAMESPACE &>/dev/null; then
    kubectl delete namespace $NAMESPACE --timeout=60s
    echo -e "${GREEN}Namespace '$NAMESPACE' deleted.${NC}"
else
    echo -e "${YELLOW}Namespace '$NAMESPACE' does not exist.${NC}"
fi

# Optionally delete the Kind cluster
if [ "$DELETE_CLUSTER" == "--delete-cluster" ] || [ "$DELETE_CLUSTER" == "-d" ]; then
    echo -e "\n${GREEN}Deleting Kind cluster...${NC}"
    if cluster_exists; then
        kind delete cluster --name ${CLUSTER_NAME}
        echo -e "${GREEN}Kind cluster '${CLUSTER_NAME}' deleted.${NC}"
    else
        echo -e "${YELLOW}Kind cluster '${CLUSTER_NAME}' does not exist.${NC}"
    fi
else
    echo -e "\n${YELLOW}Note: Kind cluster '${CLUSTER_NAME}' was not deleted.${NC}"
    echo -e "To delete the cluster, run: $0 --delete-cluster"
fi

echo -e "\n${GREEN}===============================================${NC}"
echo -e "${GREEN}  Cleanup Complete!${NC}"
echo -e "${GREEN}===============================================${NC}"
