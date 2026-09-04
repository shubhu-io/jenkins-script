#!/usr/bin/env bash
set -euo pipefail

# Setup SSL with Nginx for Jenkins
# Usage: ./setup-ssl-nginx.sh --domain DOMAIN [options]
# Options:
#   --domain DOMAIN       Domain name for the certificate
#   --cert-dir DIR        Certificate storage directory
#   --jenkins-url URL     Internal Jenkins URL (default: http://localhost:8080)
#   --letsencrypt         Use Let's Encrypt instead of self-signed
#   --email EMAIL         Email for Let's Encrypt registration
#   --skip-nginx          Don't configure Nginx (just generate certs)

DOMAIN=""
CERT_DIR="/etc/nginx/ssl"
JENKINS_INTERNAL_URL="${JENKINS_INTERNAL_URL:-http://localhost:8080}"
USE_LETSENCRYPT=false
EMAIL=""
SKIP_NGINX=false
NGINX_CONF_DIR="/etc/nginx"
CONF_DIR="$(cd "$(dirname "$0")" && pwd)"

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --domain) DOMAIN="$2"; shift 2 ;;
        --cert-dir) CERT_DIR="$2"; shift 2 ;;
        --jenkins-url) JENKINS_INTERNAL_URL="$2"; shift 2 ;;
        --letsencrypt) USE_LETSENCRYPT=true; shift ;;
        --email) EMAIL="$2"; shift 2 ;;
        --skip-nginx) SKIP_NGINX=true; shift ;;
        *) error "Unknown option: $1" ;;
    esac
done

[[ -z "${DOMAIN}" ]] && error "--domain is required"

check_prerequisites() {
    log "Checking prerequisites..."

    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root"
    fi

    # Install Nginx if not present
    if ! command -v nginx &>/dev/null; then
        log "Installing Nginx..."
        if command -v apt-get &>/dev/null; then
            apt-get update && apt-get install -y nginx
        elif command -v yum &>/dev/null; then
            yum install -y nginx
        fi
    fi

    if [[ "${USE_LETSENCRYPT}" == true ]]; then
        if ! command -v certbot &>/dev/null; then
            log "Installing Certbot..."
            apt-get install -y certbot python3-certbot-nginx 2>/dev/null || \
            yum install -y certbot python3-certbot-nginx 2>/dev/null || \
            error "Could not install certbot"
        fi

        [[ -z "${EMAIL}" ]] && error "--email is required for Let's Encrypt"
    fi

    log "Prerequisites OK"
}

generate_self_signed_cert() {
    log "Generating self-signed certificate for ${DOMAIN}..."
    mkdir -p "${CERT_DIR}"

    # Generate private key
    openssl genrsa -out "${CERT_DIR}/jenkins.key" 2048

    # Generate CSR
    openssl req -new \
        -key "${CERT_DIR}/jenkins.key" \
        -out "${CERT_DIR}/jenkins.csr" \
        -subj "/C=US/ST=State/L=City/O=Organization/CN=${DOMAIN}"

    # Generate self-signed certificate
    openssl x509 -req -days 365 \
        -in "${CERT_DIR}/jenkins.csr" \
        -signkey "${CERT_DIR}/jenkins.key" \
        -out "${CERT_DIR}/jenkins.crt" \
        -extfile <(echo "subjectAltName=DNS:${DOMAIN},DNS:www.${DOMAIN}")

    # Generate DH parameters
    openssl dhparam -out "${CERT_DIR}/dhparam.pem" 2048

    log "Certificate generated:"
    log "  Key:  ${CERT_DIR}/jenkins.key"
    log "  Cert: ${CERT_DIR}/jenkins.crt"
}

setup_letsencrypt() {
    log "Obtaining Let's Encrypt certificate..."
    certbot certonly --nginx \
        -d "${DOMAIN}" \
        --non-interactive \
        --agree-tos \
        --email "${EMAIL}"

    log "Let's Encrypt certificate obtained"
}

configure_nginx() {
    if [[ "${SKIP_NGINX}" == true ]]; then
        log "Skipping Nginx configuration"
        return
    fi

    log "Configuring Nginx..."

    # Copy or generate Nginx config
    if [[ -f "${CONF_DIR}/jenkins-nginx.conf" ]]; then
        cp "${CONF_DIR}/jenkins-nginx.conf" "${NGINX_CONF_DIR}/sites-available/jenkins.conf"
    else
        generate_nginx_config
    fi

    # Update config with domain
    sed -i "s/jenkins\.example\.com/${DOMAIN}/g" "${NGINX_CONF_DIR}/sites-available/jenkins.conf"
    sed -i "s|/etc/nginx/ssl|${CERT_DIR}|g" "${NGINX_CONF_DIR}/sites-available/jenkins.conf"

    # Enable site
    ln -sf "${NGINX_CONF_DIR}/sites-available/jenkins.conf" \
        "${NGINX_CONF_DIR}/sites-enabled/jenkins.conf"

    # Remove default site
    rm -f "${NGINX_CONF_DIR}/sites-enabled/default" 2>/dev/null || true

    # Test and reload
    nginx -t || error "Nginx configuration test failed"
    systemctl reload nginx

    log "Nginx configured successfully"
}

generate_nginx_config() {
    mkdir -p "${NGINX_CONF_DIR}/sites-available"

    cat > "${NGINX_CONF_DIR}/sites-available/jenkins.conf" <<NGINX
upstream jenkins {
    server 127.0.0.1:8080 fail_timeout=0;
}

server {
    listen 80;
    server_name ${DOMAIN};
    return 301 https://\$server_name\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name ${DOMAIN};

    ssl_certificate ${CERT_DIR}/jenkins.crt;
    ssl_certificate_key ${CERT_DIR}/jenkins.key;
    ssl_dhparam ${CERT_DIR}/dhparam.pem;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers on;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";

    location / {
        proxy_pass http://jenkins;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_redirect \$scheme://\$host/ http://\$host/;
        proxy_read_timeout 90;
        proxy_connect_timeout 90;
        proxy_buffering off;
        proxy_request_buffering off;
    }

    location /ws/ {
        proxy_pass http://jenkins/ws;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }

    location /github-webhook/ {
        proxy_pass http://jenkins/github-webhook/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
NGINX
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  SSL Setup Complete!"
    echo "============================================"
    echo ""
    echo "  Domain:     ${DOMAIN}"
    echo "  Cert Dir:   ${CERT_DIR}"
    echo "  Jenkins:    ${JENKINS_INTERNAL_URL}"
    echo ""
    if [[ "${USE_LETSENCRYPT}" == true ]]; then
        echo "  HTTPS URL:  https://${DOMAIN}"
        echo "  Auto-renew: certbot renew"
    else
        echo "  HTTPS URL:  https://${DOMAIN}"
        echo "  NOTE:       Self-signed certificate — browsers will warn"
        echo "  Import CA:  ${CERT_DIR}/jenkins.crt"
    fi
    echo ""
    echo "  Don't forget to:"
    echo "    1. Update Jenkins URL: Manage Jenkins > System > Jenkins URL"
    echo "    2. Update GitHub webhook URL to use https://"
    echo "    3. Test: curl -I https://${DOMAIN}"
    echo ""
    echo "============================================"
}

main() {
    check_prerequisites
    if [[ "${USE_LETSENCRYPT}" == true ]]; then
        setup_letsencrypt
    else
        generate_self_signed_cert
    fi
    configure_nginx
    print_summary
}

main
