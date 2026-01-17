#!/bin/bash
# ==============================================
# Docker Build Script for MuchToDo Backend
# ==============================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
IMAGE_NAME="${IMAGE_NAME:-muchtodo-backend}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
DOCKERFILE_PATH="${DOCKERFILE_PATH:-Dockerfile}"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo -e "${YELLOW}===============================================${NC}"
echo -e "${YELLOW}  Building MuchToDo Backend Docker Image${NC}"
echo -e "${YELLOW}===============================================${NC}"

echo -e "\n${GREEN}Configuration:${NC}"
echo "  Image Name: ${IMAGE_NAME}"
echo "  Image Tag:  ${IMAGE_TAG}"
echo "  Dockerfile: ${DOCKERFILE_PATH}"
echo "  Context:    ${PROJECT_ROOT}"

# Change to project root
cd "$PROJECT_ROOT"

# Build the Docker image
echo -e "\n${GREEN}Building Docker image...${NC}"
docker build \
    -t "${IMAGE_NAME}:${IMAGE_TAG}" \
    -f "${DOCKERFILE_PATH}" \
    .

# Tag as latest if not already
if [ "$IMAGE_TAG" != "latest" ]; then
    echo -e "\n${GREEN}Tagging as latest...${NC}"
    docker tag "${IMAGE_NAME}:${IMAGE_TAG}" "${IMAGE_NAME}:latest"
fi

# Show image info
echo -e "\n${GREEN}Build complete!${NC}"
echo -e "\n${GREEN}Image details:${NC}"
docker images "${IMAGE_NAME}" --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}"

echo -e "\n${GREEN}===============================================${NC}"
echo -e "${GREEN}  Build Successful!${NC}"
echo -e "${GREEN}===============================================${NC}"
