# Jenkins Job Management via CLI

## Prerequisites

- Jenkins CLI JAR downloaded (see below)
- Admin API token configured

## Download Jenkins CLI

```bash
curl -fsSL http://localhost:8080/jnlpJars/jenkins-cli.jar -o jenkins-cli.jar
```

## Set up alias

```bash
alias jcli="java -jar jenkins-cli.jar -s http://localhost:8080/ -auth admin:YOUR_TOKEN"
```

## Common Operations

### List Jobs
```bash
# List all jobs
jcli list-jobs

# List jobs in a folder
jcli list-jobs my-folder

# List with details
jcli list-jobs -w
```

### Trigger Builds
```bash
# Trigger a build
jcli build my-job

# Trigger with parameters
jcli build my-job -p BRANCH=main -p ENVIRONMENT=staging

# Trigger and wait for completion
jcli build my-job -s

# Trigger asynchronously
jcli build my-job -a
```

### View Build Status
```bash
# Get build info
jcli console my-job 100

# Get last build
jcli console my-job

# Stream build output
jcli console my-job -f
```

### Delete Jobs
```bash
# Delete a job
jcli delete-job my-job

# Delete multiple jobs
jcli delete-job job1 job2 job3

# Delete all jobs matching pattern
jcli delete-job "test-*"
```

### Copy Jobs
```bash
# Copy a job
jcli copy-job source-job destination-job

# Copy to a folder
jcli copy-job source-job folder/destination-job
```

### Export/Import Jobs
```bash
# Export job config to file
jcli get-job my-job > my-job-config.xml

# Import job from file
jcli create-job my-job < my-job-config.xml

# Update existing job
jcli update-job my-job < my-job-config.xml

# Batch export
for job in $(jcli list-jobs); do
    jcli get-job "$job" > "${job}.xml"
done
```

### Enable/Disable Jobs
```bash
# Disable a job
jcli disable-job my-job

# Enable a job
jcli enable-job my-job
```

### Build History
```bash
# Get build numbers
jcli console my-job 1

# Get build info in XML
jcli groovy println "jenkins.model.Jenkins.instance.getItemByFullName('my-job').lastBuild.number"
```

### Manage Nodes
```bash
# List nodes
jcli list-nodes

# Take node offline
jcli offline-node my-node -m "Maintenance"

# Bring node online
jcli online-node my-node
```

### Plugin Management
```bash
# List installed plugins
jcli list-plugins

# Install a plugin
jcli install-plugin workflow-aggregator

# Check for updates
jcli list-updates

# Safe restart Jenkins
jcli safe-restart
```

## Scripts

| Script | Description |
|--------|-------------|
| `trigger-job.sh` | Trigger a job with parameters and wait for result |
| `manage-jobs.sh` | Batch operations: export, import, copy, delete |

## Best Practices

1. Use credentials IDs instead of hardcoding secrets
2. Always test job imports in staging first
3. Use folders to organize jobs
4. Version control your job configs (export regularly)
5. Use the `--wait` flag for scripts that depend on build results
