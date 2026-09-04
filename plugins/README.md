# Jenkins Plugin Management

## Essential Plugins

### Core / UI
| Plugin | Description |
|--------|-------------|
| `blueocean` | Modern pipeline visualization |
| `configuration-as-code` | Manage Jenkins config as YAML |
| `job-dsl` | Create jobs programmatically |
| `pipeline-stage-view` | Visual stage view for pipelines |

### Pipeline & SCM
| Plugin | Description |
|--------|-------------|
| `workflow-aggregator` | Core pipeline engine |
| `git` | Git integration |
| `github-branch-source` | GitHub branch/PR discovery |
| `github` | GitHub integration (webhooks, status) |

### Build Tools
| Plugin | Description |
|--------|-------------|
| `maven-plugin` | Maven integration |
| `nodejs` | NodeJS installation and tools |
| `docker-workflow` | Docker pipeline steps |

### Testing & Quality
| Plugin | Description |
|--------|-------------|
| `junit` | JUnit test results |
| `jacoco` | Code coverage |
| `sonar` | SonarQube integration |
| `warnings-ng` | Static analysis results |
| `dependency-check-jenkins-plugin` | OWASP dependency scanning |

### Security & Auth
| Plugin | Description |
|--------|-------------|
| `credentials` | Credentials management |
| `credentials-binding` | Bind credentials to builds |
| `ssh-slaves` | SSH agent connections |
| `matrix-auth` | Role-based auth |
| `role-strategy` | Advanced role-based access |
| `ldap` | LDAP authentication |

### Notifications
| Plugin | Description |
|--------|-------------|
| `slack` | Slack notifications |
| `email-ext` | Extended email notifications |

### Operations
| Plugin | Description |
|--------|-------------|
| `prometheus` | Prometheus metrics export |
| `timestamper` | Console timestamps |
| `build-discarder` | Log rotation |
| `ws-cleanup` | Workspace cleanup |

## Installing Plugins

### Via Script
```bash
chmod +x install-plugins.sh
./install-plugins.sh
```

### Via Jenkins CLI
```bash
java -jar jenkins-cli.jar -s http://localhost:8080/ install-plugin <plugin-name>
```

### Via JCasC (Configuration as Code)
```yaml
jenkins:
  systemMessage: "Jenkins configured via JCasC"
unclassified:
  globalLibraries:
    libraries:
      - name: "shared-lib"
        defaultVersion: "main"
```

## Plugin Updates

Use the `updates/` directory for safe plugin updates:
```bash
cd ../updates
./update-plugins.sh
```

## Troubleshooting

- **Plugin conflicts:** Check `http://localhost:8080/pluginManager/advanced` for safe mode
- **Failed install:** Delete `plugins/*.jpi` cache and retry
- **Memory issues:** Reduce plugin count or increase JVM heap
