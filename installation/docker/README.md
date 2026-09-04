# Running Jenkins in Docker

## Quick Start

```bash
docker-compose up -d
```

This starts Jenkins with persistent data, Docker-in-Docker support, and sensible defaults.

## Prerequisites

- Docker 20.10+
- Docker Compose v2
- At least 2 GB RAM allocated to Docker

## Files

| File | Description |
|------|-------------|
| `Dockerfile` | Custom Jenkins image with common tools |
| `docker-compose.yml` | Compose config with volumes, networking, env vars |
| `jenkins_home_init.groovy` | Init script for auto-configuring admin user |

## Custom Image

The `Dockerfile` extends the official Jenkins image with:
- Docker CLI (for Docker-in-Docker pipelines)
- Git
- kubectl (for Kubernetes deployments)
- AWS CLI
- Python 3 + pip

Build it:

```bash
docker build -t jenkins-custom:latest .
```

## Docker Compose

```bash
# Start
docker-compose up -d

# View logs
docker-compose logs -f jenkins

# Stop
docker-compose down

# Stop and remove volumes (WARNING: deletes all data)
docker-compose down -v
```

## Accessing Jenkins

- **URL:** http://localhost:8080
- **Admin password:** `docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword`
  - Or if using `jenkins_home_init.groovy`, credentials are pre-configured

## Persistent Data

Jenkins data is stored in a Docker volume (`jenkins_home`). To back up:

```bash
docker run --rm -v jenkins_home:/data -v $(pwd):/backup alpine \
    tar czf /backup/jenkins_home_backup.tar.gz -C /data .
```

## Docker-in-Docker (DinD)

The compose file includes a Docker-in-Docker sidecar. Pipelines can build Docker images by using:

```groovy
environment {
    DOCKER_HOST = 'tcp://docker:2375'
}
```

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `JENKINS_OPTS` | `--httpPort=8080` | Jenkins startup options |
| `JAVA_OPTS` | `-Xmx2g` | JVM options |
| `DOCKER_TLS_CERTDIR` | (empty) | Disable TLS for DinD |

## Production Considerations

- Use a reverse proxy (Nginx/Apache) with SSL — see [SSL setup](../ssl/)
- Set resource limits in Docker Compose or Kubernetes
- Use an external database for shared state if running multiple replicas
- See [backup strategy](../../backup-restore/) for data protection
