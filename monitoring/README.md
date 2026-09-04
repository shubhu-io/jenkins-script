# Jenkins Monitoring

## Overview

This directory contains scripts and guides for monitoring Jenkins health, managing logs, and exporting metrics.

## Scripts

| Script | Description |
|--------|-------------|
| `health-check.sh` | Check Jenkins health endpoints and alert on failures |
| `log-rotation.sh` | Automated log cleanup and archival |
| `metrics-exporter.sh` | Export Jenkins metrics to Prometheus format |

## Health Checks

### Quick Check
```bash
./health-check.sh
```

### Automated Health Monitoring (Cron)
```bash
# Check every 5 minutes
*/5 * * * * /opt/jenkins/scripts/health-check.sh --alert --slack-webhook https://hooks.slack.com/...
```

### Health Endpoints

| Endpoint | Description |
|----------|-------------|
| `http://localhost:8080/healthcheck` | Jenkins health check (requires monitor plugin) |
| `http://localhost:8080/login` | Basic connectivity check |
| `http://localhost:8080/systemInfo` | System information |
| `http://localhost:8080/manage` | Management page |

## Log Management

### Log Locations

| Log | Path |
|-----|------|
| Jenkins system log | `/var/log/jenkins/jenkins.log` |
| Build console output | `$JENKINS_HOME/jobs/*/builds/*/log` |
| Access logs | Depends on reverse proxy config |

### Log Rotation
```bash
# Manual log cleanup
./log-rotation.sh

# Automated daily cleanup
0 1 * * * /opt/jenkins/scripts/log-rotation.sh
```

## Metrics & Prometheus

### Setup
1. Install the **Prometheus** plugin in Jenkins
2. Run `metrics-exporter.sh` as a sidecar or cron job
3. Configure Prometheus to scrape the metrics endpoint

### Available Metrics

| Metric | Description |
|--------|-------------|
| `jenkins_queue_size` | Number of builds in queue |
| `jenkins_queue_wait_time` | Time builds spend in queue |
| `jenkins_builds_running` | Number of currently running builds |
| `jenkins_builds_total` | Total completed builds |
| `jenkins_nodes_online` | Number of online agents |
| `jenkins_nodes_offline` | Number of offline agents |

### Sample Prometheus Config
```yaml
scrape_configs:
  - job_name: 'jenkins'
    metrics_path: '/metrics'
    static_configs:
      - targets: ['jenkins:8080']
    basic_auth:
      username: prometheus
      password: <token>
```

## Alerting

### Slack Alerts
The `health-check.sh` script supports Slack webhooks:
```bash
./health-check.sh --slack-webhook https://hooks.slack.com/services/T.../B.../xxx
```

### Key Alerts to Configure
- Jenkins is down
- Build queue > 10 items
- Agent offline for > 30 minutes
- Disk space < 10% free
- JVM heap usage > 80%

## Disk Space Monitoring

Monitor Jenkins home disk usage:
```bash
df -h /var/lib/jenkins
du -sh /var/lib/jenkins/jobs/*/builds/*
```
