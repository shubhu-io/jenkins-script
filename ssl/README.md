# SSL/TLS for Jenkins

## Overview

Jenkins should always run behind a reverse proxy with SSL/TLS for production use. This directory provides scripts and configurations for setting up HTTPS.

## Options

| Method | Description | Best For |
|--------|-------------|----------|
| **Self-Signed Certificate** | Quick testing | Development, internal use |
| **Let's Encrypt** | Free trusted certificate | Public-facing servers |
| **Custom Certificate** | Your own CA | Enterprise environments |
| **Cloud Provider** | AWS ALB, GCP LB, Azure LB | Cloud deployments |

## Files

| File | Description |
|------|-------------|
| `setup-ssl-nginx.sh` | Automated Nginx + self-signed cert setup |
| `jenkins-nginx.conf` | Nginx reverse proxy config for Jenkins |

## Quick Setup (Self-Signed)

```bash
sudo ./setup-ssl-nginx.sh --domain jenkins.example.com
```

## Let's Encrypt Setup

```bash
# Install certbot
sudo apt install certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d jenkins.example.com

# Auto-renewal
sudo crontab -e
# Add: 0 12 * * * /usr/bin/certbot renew --quiet
```

## Nginx Configuration

See `jenkins-nginx.conf` for a complete Nginx reverse proxy configuration.

Key features:
- HTTPS termination
- HTTP to HTTPS redirect
- WebSocket support for agent connections
- Proper proxy headers
- Security headers
- Rate limiting

## AWS ALB Setup

For AWS, use an Application Load Balancer:
1. Create an ALB with HTTPS listener (port 443)
2. Upload your certificate to AWS Certificate Manager
3. Configure target group pointing to Jenkins on port 8080
4. Redirect HTTP (80) to HTTPS (443)

## Configuration as Code (JCasC)

Update Jenkins URL to use HTTPS:

```yaml
unclassified:
  location:
    url: "https://jenkins.example.com/"
    adminAddress: "admin@example.com"
```

## Webhook Configuration

When using HTTPS, update your GitHub webhook URL:
- Old: `http://jenkins.example.com:8080/github-webhook/`
- New: `https://jenkins.example.com/github-webhook/`

## Troubleshooting

### Mixed Content Errors
Ensure Jenkins is configured to use HTTPS in **Manage Jenkins > System**:
- Set "Jenkins URL" to `https://jenkins.example.com/`

### Certificate Warnings
- Self-signed: Import the CA cert into your browser trust store
- Let's Encrypt: Check certbot renewal is working

### WebSocket Issues
Ensure Nginx config includes WebSocket upgrade headers (see `jenkins-nginx.conf`).

### SSL Handshake Failure
```bash
# Test SSL
openssl s_client -connect jenkins.example.com:443 -servername jenkins.example.com

# Check certificate expiry
echo | openssl s_client -connect jenkins.example.com:443 2>/dev/null | openssl x509 -noout -dates
```
