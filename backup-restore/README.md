# Jenkins Backup & Restore Strategy

## What to Back Up

| Component | Path | Priority |
|-----------|------|----------|
| **Jenkins Home** | `$JENKINS_HOME` | Critical |
| **Job Configs** | `$JENKINS_HOME/jobs/*/config.xml` | High |
| **Credentials** | `$JENKINS_HOME/credentials.xml` | High |
| **Secrets** | `$JENKINS_HOME/secrets/` | Critical |
| **Plugins** | `$JENKINS_HOME/plugins/` | Medium |
| **Users** | `$JENKINS_HOME/users/` | High |
| **Shared Libraries** | `$JENKINS_HOME/user-libs/` | Medium |
| **Configuration** | `$JENKINS_HOME/*.xml` | High |
| **Nodes/Agents** | `$JENKINS_HOME/nodes/` | Medium |

## What NOT to Back Up

| Component | Path | Reason |
|-----------|------|--------|
| Workspace | `$JENKINS_HOME/workspace/` | Rebuildable from SCM |
| Build history artifacts | `$JENKINS_HOME/jobs/*/builds/*/archive` | Large, non-critical |
| Logs | `$JENKINS_HOME/logs/` | Regenerable |
| War files | `$JENKINS_HOME/war/` | Downloadable |

## Backup Schedule

| Frequency | Type | Retention |
|-----------|------|-----------|
| Daily | Full `$JENKINS_HOME` | 7 days |
| Weekly | Full backup to S3/GCS | 30 days |
| Before upgrades | Full snapshot | Until verified |

## Using the Backup Script

```bash
# Full backup
./backup.sh

# Custom backup location
BACKUP_DIR=/mnt/backup ./backup.sh

# With S3 upload
BACKUP_DIR=/mnt/backup S3_BUCKET=s3://my-jenkins-backups ./backup.sh
```

## Using the Restore Script

```bash
# Restore from backup
sudo ./restore.sh /path/to/backup.tar.gz

# Restore to a different location
sudo ./restore.sh /path/to/backup.tar.gz /opt/jenkins-restore
```

## Automated Backups with Cron

```bash
# Daily backup at 2 AM
0 2 * * * /opt/jenkins/scripts/backup.sh >> /var/log/jenkins-backup.log 2>&1

# Weekly full backup on Sundays at 3 AM
0 3 * * 0 /opt/jenkins/scripts/backup.sh --full >> /var/log/jenkins-backup.log 2>&1
```

## AWS S3 Backup Setup

```bash
# Install AWS CLI
sudo yum install -y awscli  # Amazon Linux
sudo apt install -y awscli  # Ubuntu

# Configure credentials
aws configure

# Set environment variables
export S3_BUCKET=s3://my-jenkins-backups
export BACKUP_DIR=/tmp/jenkins-backups

# Run backup with S3 upload
./backup.sh
```

## Disaster Recovery

### Scenario 1: Jenkins Server Failure
1. Provision new server
2. Install Jenkins (see `installation/` directory)
3. Stop Jenkins
4. Restore backup
5. Start Jenkins
6. Verify functionality

### Scenario 2: Corrupted Configuration
1. Stop Jenkins
2. Restore specific config files
3. Start Jenkins
4. Verify and test

### Scenario 3: Data Center Migration
1. Take final backup
2. Provision new infrastructure
3. Install Jenkins
4. Restore backup
5. Update DNS/webhooks to point to new server
6. Test everything

## Monitoring Backup Health

Check backup status:
```bash
# Check latest backup
ls -la /opt/jenkins/backups/ | tail -5

# Verify backup integrity
tar tzf /opt/jenkins/backups/jenkins_backup_*.tar.gz | head -20
```

## Security Notes

- Backup files contain **credentials and secrets** — encrypt them
- Restrict access to backup storage
- Use encrypted transfer (SCP, S3 with SSE)
- Test restores regularly — a backup you can't restore is worthless
