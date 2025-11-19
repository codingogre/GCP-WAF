#!/bin/bash

# Setup HTTPS with self-signed SSL certificate
# Note: This will show browser warnings, but useful for testing/development

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
LB_NAME="gaig-pdf-lb"
URL_MAP_NAME="gaig-pdf-url-map"
HTTPS_PROXY_NAME="gaig-pdf-https-proxy"
FORWARDING_RULE_HTTPS_NAME="gaig-pdf-https-rule"
SSL_CERT_NAME="gaig-pdf-self-signed-cert"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Setting up HTTPS with Self-Signed Certificate${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Get Load Balancer IP
LB_IP=$(gcloud compute addresses describe ${LB_NAME}-ip --global --format="get(address)")
echo -e "${YELLOW}Load Balancer IP: $LB_IP${NC}"
echo ""

# Create temporary directory for certificates
CERT_DIR=$(mktemp -d)
echo -e "${YELLOW}Creating self-signed certificate...${NC}"

# Generate private key
openssl genrsa -out "$CERT_DIR/private.key" 2048

# Generate certificate signing request
openssl req -new -key "$CERT_DIR/private.key" -out "$CERT_DIR/cert.csr" \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=$LB_IP"

# Generate self-signed certificate (valid for 365 days)
openssl x509 -req -days 365 -in "$CERT_DIR/cert.csr" \
    -signkey "$CERT_DIR/private.key" -out "$CERT_DIR/certificate.crt"

echo -e "${GREEN}Certificate created successfully${NC}"
echo ""

# Upload certificate to GCP
echo -e "${YELLOW}Uploading certificate to GCP...${NC}"
gcloud compute ssl-certificates create $SSL_CERT_NAME \
    --certificate="$CERT_DIR/certificate.crt" \
    --private-key="$CERT_DIR/private.key" \
    --global \
    2>/dev/null || echo -e "${BLUE}SSL certificate already exists, deleting and recreating...${NC}"

# If certificate exists, delete and recreate
if [ $? -ne 0 ]; then
    # Check if it's being used by HTTPS proxy
    gcloud compute target-https-proxies delete $HTTPS_PROXY_NAME --quiet 2>/dev/null || true
    gcloud compute forwarding-rules delete $FORWARDING_RULE_HTTPS_NAME --global --quiet 2>/dev/null || true

    gcloud compute ssl-certificates delete $SSL_CERT_NAME --quiet 2>/dev/null || true

    gcloud compute ssl-certificates create $SSL_CERT_NAME \
        --certificate="$CERT_DIR/certificate.crt" \
        --private-key="$CERT_DIR/private.key" \
        --global
fi

# Create HTTPS proxy
echo -e "${YELLOW}Creating HTTPS target proxy...${NC}"
gcloud compute target-https-proxies create $HTTPS_PROXY_NAME \
    --url-map=$URL_MAP_NAME \
    --ssl-certificates=$SSL_CERT_NAME \
    2>/dev/null || echo -e "${BLUE}HTTPS proxy already exists, updating...${NC}"

# Update HTTPS proxy if it already exists
gcloud compute target-https-proxies update $HTTPS_PROXY_NAME \
    --ssl-certificates=$SSL_CERT_NAME \
    2>/dev/null || true

# Create HTTPS forwarding rule
echo -e "${YELLOW}Creating HTTPS forwarding rule...${NC}"
gcloud compute forwarding-rules create $FORWARDING_RULE_HTTPS_NAME \
    --global \
    --target-https-proxy=$HTTPS_PROXY_NAME \
    --address=${LB_NAME}-ip \
    --ports=443 \
    2>/dev/null || echo -e "${BLUE}HTTPS forwarding rule already exists${NC}"

# Clean up temporary files
rm -rf "$CERT_DIR"

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Self-Signed SSL Setup Complete!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}Your application is accessible at: https://$LB_IP${NC}"
echo ""
echo -e "${YELLOW}IMPORTANT:${NC}"
echo -e "${RED}Your browser will show a security warning because the certificate is self-signed.${NC}"
echo ""
echo -e "${YELLOW}To proceed in your browser:${NC}"
echo "  Chrome: Click 'Advanced' → 'Proceed to $LB_IP (unsafe)'"
echo "  Firefox: Click 'Advanced' → 'Accept the Risk and Continue'"
echo "  Safari: Click 'Show Details' → 'visit this website'"
echo ""
echo -e "${YELLOW}To use with curl (ignore certificate):${NC}"
echo "  curl -k https://$LB_IP"
echo ""
echo -e "${BLUE}For production use, get a real domain and use ./setup-ssl.sh instead${NC}"
echo ""
