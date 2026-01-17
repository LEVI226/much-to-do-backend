#!/bin/bash
# ==============================================
# Docker Run Script for MuchToDo (docker-compose)
# ==============================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Change to project root
cd "$PROJECT_ROOT"

# Parse arguments
ACTION="${1:-up}"

echo -e "${YELLOW}===============================================${NC}"
echo -e "${YELLOW}  MuchToDo Docker Compose Management${NC}"
echo -e "${YELLOW}===============================================${NC}"

case "$ACTION" in
    up)
        echo -e "\n${GREEN}Starting services...${NC}"
        docker-compose up -d --build
        
        echo -e "\n${GREEN}Waiting for services to be healthy...${NC}"
        sleep 5
        
        echo -e "\n${GREEN}Service status:${NC}"
        docker-compose ps
        
        echo -e "\n${GREEN}===============================================${NC}"
        echo -e "${GREEN}  Services Started!${NC}"
        echo -e "${GREEN}===============================================${NC}"
        echo -e "\nAPI available at: ${YELLOW}http://localhost:8080${NC}"
        echo -e "Health check:     ${YELLOW}http://localhost:8080/health${NC}"
        echo -e "Swagger docs:     ${YELLOW}http://localhost:8080/swagger/index.html${NC}"
        ;;
    down)
        echo -e "\n${GREEN}Stopping services...${NC}"
        docker-compose down
        echo -e "\n${GREEN}Services stopped.${NC}"
        ;;
    restart)
        echo -e "\n${GREEN}Restarting services...${NC}"
        docker-compose restart
        echo -e "\n${GREEN}Services restarted.${NC}"
        ;;
    logs)
        echo -e "\n${GREEN}Showing logs (Ctrl+C to exit)...${NC}"
        docker-compose logs -f
        ;;
    status)
        echo -e "\n${GREEN}Service status:${NC}"
        docker-compose ps
        ;;
    clean)
        echo -e "\n${YELLOW}Stopping and removing all containers, volumes, and networks...${NC}"
        docker-compose down -v --remove-orphans
        echo -e "\n${GREEN}Cleanup complete.${NC}"
        ;;
    *)
        echo -e "${RED}Unknown action: $ACTION${NC}"
        echo -e "\nUsage: $0 {up|down|restart|logs|status|clean}"
        echo -e "  up      - Start all services (default)"
        echo -e "  down    - Stop all services"
        echo -e "  restart - Restart all services"
        echo -e "  logs    - Show service logs"
        echo -e "  status  - Show service status"
        echo -e "  clean   - Stop and remove all containers, volumes, networks"
        exit 1
        ;;
esac
