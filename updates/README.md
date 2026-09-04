# Jenkins Update Strategy

## Overview

Safe update procedures for Jenkins core and plugins with backup, compatibility checks, and rollback support.

## Files

| Script | Description |
|--------|-------------|
| `update-jenkins.sh` | Update Jenkins LTS with pre-update backup |
| `update-plugins.sh` | Update plugins with compatibility validation |

## Update Procedure

### Recommended Order
1. **Backup** current state
2. **Update plugins** first (they're usually backward-compatible)
3. **Update Jenkins core** (may require plugin updates to work)
4. **Test** in staging before production

### Update Frequency
- **Jenkins LTS:** Every 3 months (follow [Jenkins LTS releases](https://www.changelogroups.com/))
- **Plugins:** Monthly for critical security patches
- **Never auto-update** without testing

## Jenkins Core Update

```bash
./update-jenkins.sh
```

The script:
1. Creates a backup
2. Checks current version vs available
3. Downloads the new version
4. Restarts Jenkins
5. Verifies the update

## Plugin Updates

```bash
./update-plugins.sh
```

The script:
1. Lists currently installed plugins
2. Checks for available updates
3. Updates plugins one by one
4. Logs any failures
5. Restarts Jenkins

## Rollback

If an update causes issues:

```bash
# Restore from pre-update backup
sudo ../backup-restore/restore.sh /opt/jenkins/backups/jenkins_backup_PRE_UPDATE_*.tar.gz

# Or specific plugin rollback
java -jar jenkins-cli.jar -s http://localhost:8080/ install-plugin <plugin>:<old-version> -deploy
```

## Testing Updates

1. **Staging environment:** Always test updates in a staging environment first
2. **Blue/Green deployment:** Spin up a parallel Jenkins with new version, migrate jobs
3. **Test suite:** Run your critical pipelines after update
4. **Monitor:** Watch for errors in the first 24 hours

## Common Issues After Update

| Issue | Solution |
|-------|----------|
| Plugin compatibility errors | Update conflicting plugins or pin versions |
| Job DSL scripts broken | Check DSL syntax changes in release notes |
| Pipeline syntax changed | Check [Jenkins Pipeline Changelog](https://www.jenkins.io/changelog/) |
| Memory issues after update | Increase JVM heap, review plugin memory usage |
| UI broken | Clear browser cache, try incognito mode |
