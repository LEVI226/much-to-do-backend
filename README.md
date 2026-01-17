# MuchToDo - DevOps Assessment

A containerized Golang REST API with MongoDB, deployed to Kubernetes using Kind.

## 📁 Project Structure

```
much-to-do-feature-backend-only/
├── Server/MuchToDo/          # Go backend application source
├── Dockerfile                # Multi-stage Docker build
├── docker-compose.yml        # Local development environment
├── .dockerignore             # Docker build exclusions
├── kubernetes/               # Kubernetes manifests
│   ├── namespace.yaml
│   ├── mongodb/
│   │   ├── mongodb-secret.yaml
│   │   ├── mongodb-configmap.yaml
│   │   ├── mongodb-pvc.yaml
│   │   ├── mongodb-deployment.yaml
│   │   └── mongodb-service.yaml
│   ├── backend/
│   │   ├── backend-secret.yaml
│   │   ├── backend-configmap.yaml
│   │   ├── backend-deployment.yaml
│   │   └── backend-service.yaml
│   └── ingress.yaml
├── scripts/
│   ├── docker-build.sh       # Build Docker image
│   ├── docker-run.sh         # Manage docker-compose
│   ├── k8s-deploy.sh         # Deploy to Kubernetes
│   └── k8s-cleanup.sh        # Cleanup Kubernetes resources
└── README.md
```

## 🔧 Prerequisites

- **Docker** (v20.10+)
- **Docker Compose** (v2.0+)
- **kubectl** (v1.28+)
- **Kind** (v0.20+) - Kubernetes in Docker

### Install Kind (Windows PowerShell)

```powershell
# Using Chocolatey
choco install kind

# Or download binary
curl -Lo kind-windows-amd64.exe https://kind.sigs.k8s.io/dl/v0.20.0/kind-windows-amd64
Move-Item .\kind-windows-amd64.exe ~\bin\kind.exe
```

## 🐳 Phase 1: Docker Setup

### Build Docker Image

```bash
# Using script
./scripts/docker-build.sh

# Or manually
docker build -t muchtodo-backend:latest .
```

### Run with Docker Compose

```bash
# Start all services
./scripts/docker-run.sh up

# Or manually
docker-compose up -d --build

# Check status
docker-compose ps

# View logs
docker-compose logs -f backend

# Stop services
./scripts/docker-run.sh down
```

### Test the Application

```bash
# Health check
curl http://localhost:8080/health

# API root
curl http://localhost:8080/

# Swagger documentation
# Open in browser: http://localhost:8080/swagger/index.html
```

## ☸️ Phase 2: Kubernetes Deployment

### Option A: Automated Deployment

```bash
# Deploy everything (creates cluster, builds image, deploys)
./scripts/k8s-deploy.sh

# Cleanup
./scripts/k8s-cleanup.sh                 # Delete namespace only
./scripts/k8s-cleanup.sh --delete-cluster # Delete cluster too
```

### Option B: Manual Deployment

```bash
# 1. Create Kind cluster with port mapping
cat <<EOF | kind create cluster --name muchtodo --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    extraPortMappings:
      - containerPort: 30080
        hostPort: 30080
EOF

# 2. Build and load image
docker build -t muchtodo-backend:latest .
kind load docker-image muchtodo-backend:latest --name muchtodo

# 3. Apply manifests
kubectl apply -f kubernetes/namespace.yaml
kubectl apply -f kubernetes/mongodb/
kubectl apply -f kubernetes/backend/
kubectl apply -f kubernetes/ingress.yaml

# 4. Check status
kubectl get pods -n muchtodo
kubectl get svc -n muchtodo
```

### Access the Application

```bash
# Via NodePort (direct)
curl http://localhost:30080/health

# Via port-forward
kubectl port-forward svc/backend 8080:8080 -n muchtodo
curl http://localhost:8080/health
```

## 📡 API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Health check |
| GET | `/` | Welcome message |
| GET | `/swagger/*` | API documentation |
| POST | `/auth/register` | Register user |
| POST | `/auth/login` | Login |
| POST | `/auth/logout` | Logout |
| GET | `/users/me` | Get current user |
| PUT | `/users/me` | Update user |
| DELETE | `/users/me` | Delete user |
| GET | `/todos/` | List todos |
| POST | `/todos/` | Create todo |
| GET | `/todos/:id` | Get todo |
| PUT | `/todos/:id` | Update todo |
| DELETE | `/todos/:id` | Delete todo |

## ⚙️ Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `PORT` | Server port | `8080` |
| `MONGO_URI` | MongoDB connection string | - |
| `DB_NAME` | Database name | `much_todo_db` |
| `JWT_SECRET_KEY` | JWT signing key | - |
| `JWT_EXPIRATION_HOURS` | Token expiration | `72` |
| `ENABLE_CACHE` | Enable Redis caching | `false` |
| `REDIS_ADDR` | Redis address | `localhost:6379` |
| `LOG_LEVEL` | Logging level | `DEBUG` |
| `LOG_FORMAT` | Log format (json/text) | `json` |

## 🔍 Troubleshooting

### Docker Issues

```bash
# Check container logs
docker-compose logs backend

# Rebuild without cache
docker-compose build --no-cache

# Reset everything
./scripts/docker-run.sh clean
```

### Kubernetes Issues

```bash
# Check pod status
kubectl get pods -n muchtodo
kubectl describe pod <pod-name> -n muchtodo

# Check logs
kubectl logs -f deployment/backend -n muchtodo
kubectl logs -f deployment/mongodb -n muchtodo

# Check events
kubectl get events -n muchtodo --sort-by='.lastTimestamp'

# Restart deployment
kubectl rollout restart deployment/backend -n muchtodo
```

### Common Problems

1. **Backend pods in CrashLoopBackOff**: Check MongoDB is running and connection string is correct
2. **Image not found**: Ensure image is loaded into Kind with `kind load docker-image`
3. **NodePort not accessible**: Verify Kind cluster was created with port mappings

## 📋 Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Kind Cluster                          │
│  ┌─────────────────────────────────────────────────────┐ │
│  │                 muchtodo namespace                   │ │
│  │                                                      │ │
│  │  ┌─────────────┐        ┌─────────────────────────┐ │ │
│  │  │   Ingress   │───────▶│    Backend Service      │ │ │
│  │  │   (nginx)   │        │    (NodePort:30080)     │ │ │
│  │  └─────────────┘        └───────────┬─────────────┘ │ │
│  │                                      │               │ │
│  │                          ┌───────────▼─────────────┐ │ │
│  │                          │   Backend Deployment    │ │ │
│  │                          │   (2 replicas)          │ │ │
│  │                          └───────────┬─────────────┘ │ │
│  │                                      │               │ │
│  │                          ┌───────────▼─────────────┐ │ │
│  │                          │   MongoDB Service       │ │ │
│  │                          │   (ClusterIP)           │ │ │
│  │                          └───────────┬─────────────┘ │ │
│  │                                      │               │ │
│  │                          ┌───────────▼─────────────┐ │ │
│  │                          │   MongoDB Deployment    │ │ │
│  │                          │   + PVC (1Gi)           │ │ │
│  │                          └─────────────────────────┘ │ │
│  └─────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────┘
```

## 📝 License

Apache 2.0
