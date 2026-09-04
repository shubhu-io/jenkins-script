# Jenkins + Ansible Integration

## Overview

Ansible playbooks and roles for provisioning Jenkins agents and deploying applications.

## Files

| File | Description |
|------|-------------|
| `Jenkinsfile.ansible` | Pipeline: lint → test → provision → deploy |
| `playbook.yml` | App deployment playbook |
| `inventory.ini` | Example inventory |
| `ansible.cfg` | Ansible configuration |
| `roles/jenkins-agent/` | Role to provision Jenkins agents |
| `deploy.sh` | Ansible wrapper script |

## Directory Structure

```
ansible/
├── Jenkinsfile.ansible
├── playbook.yml
├── inventory.ini
├── ansible.cfg
├── deploy.sh
└── roles/
    └── jenkins-agent/
        ├── tasks/main.yml
        ├── defaults/main.yml
        ├── handlers/main.yml
        └── templates/
            └── jenkins-agent.service.j2
```

## Quick Start

```bash
# Provision Jenkins agents
ansible-playbook -i inventory.ini roles/jenkins-agent/tasks/main.yml

# Deploy application
ansible-playbook -i inventory.ini playbook.yml

# Or use the wrapper
./deploy.sh staging deploy
```

## Inventory Groups

| Group | Description |
|-------|-------------|
| `[jenkins_master]` | Jenkins controller server |
| `[jenkins_agents]` | Jenkins build agents |
| `[web]` | Web application servers |
| `[db]` | Database servers |
| `[cache]` | Cache servers (Redis, etc.) |

## Ansible Vault

Store secrets encrypted:

```bash
# Create encrypted variable
ansible-vault create group_vars/all/vault.yml

# Edit encrypted variable
ansible-vault edit group_vars/all/vault.yml

# Run with vault
ansible-playbook -i inventory.ini playbook.yml --ask-vault-pass

# Or use vault password file
ansible-playbook -i inventory.ini playbook.yml --vault-password-file=~/.vault_pass
```

## Best Practices

1. **Use roles** for reusable components
2. **Encrypt secrets** with Ansible Vault
3. **Use tags** for selective execution
4. **Test with `--check` mode** before applying
5. **Use `--limit`** to target specific hosts
6. **Version control** playbooks alongside application code
