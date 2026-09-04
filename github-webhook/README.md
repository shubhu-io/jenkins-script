# GitHub Webhook Integration

## Overview

This guide sets up Jenkins to automatically trigger builds when code is pushed to GitHub or when pull requests are opened/updated.

## Prerequisites

- Jenkins with the `github` and `github-branch-source` plugins installed
- A GitHub repository
- Network connectivity between GitHub and Jenkins (or a webhook proxy)

## Setup Steps

### 1. Configure GitHub Plugin in Jenkins

1. Go to **Manage Jenkins** > **System**
2. Scroll to **GitHub** section
3. Click **Add GitHub Server**
4. Enter a name (e.g., `GitHub`)
5. Select **Manage hooks** = checked
6. Click **Advanced** and set:
   - **Hook URL:** `http://<JENKINS_URL>/github-webhook/`
   - **Name:** `GitHub`
7. Click **Add** under Credentials and add a GitHub personal access token:
   - Go to GitHub > Settings > Developer settings > Personal access tokens
   - Create token with `repo` and `admin:repo_hook` scopes
8. Test the connection

### 2. Configure Webhook in GitHub Repository

1. Go to your repository > **Settings** > **Webhooks**
2. Click **Add webhook**
3. Configure:
   - **Payload URL:** `http://<JENKINS_URL>/github-webhook/`
   - **Content type:** `application/json`
   - **Secret:** (optional, set matching value in Jenkins config)
   - **Events:** Select individual events:
     - Pushes
     - Pull requests
     - Pull request reviews
     - Branch or tag creation
4. Click **Add webhook**

### 3. Create a Multibranch Pipeline Job

1. Go to **New Item** > **Multibranch Pipeline**
2. Under **Branch Sources**, add **GitHub**
3. Configure:
   - **Credentials:** Select your GitHub token
   - **Repository URL:** `https://github.com/org/repo.git`
   - **Behaviours:**
     - Discover branches: All branches
     - Discover pull requests from origin
4. **Build Configuration:** by Jenkinsfile
5. Save

### 4. Test the Integration

1. Push a commit to your repository
2. Check Jenkins — a new build should start automatically
3. Open a PR — a separate build should trigger

## Webhook Payload Example

See `webhook-payload.json` for a sample GitHub push event payload.

## Troubleshooting

### Webhook not triggering builds

1. Check webhook delivery log in GitHub:
   - Repository > Settings > Webhooks > Click webhook > Recent Deliveries
2. Check Jenkins logs for errors
3. Verify the webhook URL is accessible from GitHub
4. If using HTTPS, ensure the certificate is valid
5. Check firewall rules allow incoming connections on port 8080/443

### Multiple builds triggering

- Disable "Trigger builds remotely" if using webhooks
- Use `disableConcurrentBuilds()` in your Jenkinsfile

### Pull request builds not working

- Ensure `github-branch-source` plugin is installed
- Check that "Discover pull requests from origin" is configured in the job
- Verify the GitHub token has `repo` scope

### Webhook behind a firewall/proxy

- Use a webhook proxy service (e.g., smee.io for testing)
- Configure a reverse proxy (Nginx/Apache) in front of Jenkins
- See `../ssl/` for HTTPS setup

## Security Best Practices

1. Always use HTTPS for the webhook URL
2. Set a webhook secret and validate it in Jenkins
3. Use a dedicated GitHub app/token with minimal scopes
4. Restrict which events trigger builds
5. See `../security/` for full Jenkins security hardening
