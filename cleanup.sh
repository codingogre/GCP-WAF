#!/bin/bash

# Cleanup script to remove all Load Balancer and Cloud Armor resources
# WARNING: This will remove all resources created by setup-lb-armor.sh

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
LB_NAME="gaig-pdf-lb"
NEG_NAME="gaig-pdf-neg"
REGION="us-central1"
BACKEND_SERVICE_NAME="gaig-pdf-backend"
URL_MAP_NAME="gaig-pdf-url-map"
HTTP_PROXY_NAME="gaig-pdf-http-proxy"
HTTPS_PROXY_NAME="gaig-pdf-https-proxy"
FORWARDING_RULE_NAME="gaig-pdf-http-rule"
FORWARDING_RULE_HTTPS_NAME="gaig-pdf-https-rule"
ARMOR_POLICY_NAME="gaig-pdf-armor-policy"
SSL_CERT_NAME="gaig-pdf-ssl-cert"
SELF_SIGNED_CERT_NAME="gaig-pdf-self-signed-cert"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${RED}================================================================${NC}"
echo -e "${RED}WARNING: This will delete all Load Balancer resources${NC}"
echo -e "${RED}================================================================${NC}"
echo ""
echo "This will remove:"
echo "- HTTP(S) Load Balancer"
echo "- Forwarding rules"
echo "- Target proxies"
echo "- Backend service"
echo "- Serverless NEG"
echo "- Cloud Armor security policy"
echo "- SSL certificates"
echo "- Static IP address"
echo ""
echo -e "${YELLOW}Your Cloud Run service will NOT be deleted.${NC}"
echo ""
read -p "Are you sure you want to proceed? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo -e "${YELLOW}Starting cleanup...${NC}"

# Set project
gcloud config set project $PROJECT_ID

# Delete HTTPS forwarding rule
echo -e "${YELLOW}Deleting HTTPS forwarding rule...${NC}"
gcloud compute forwarding-rules delete $FORWARDING_RULE_HTTPS_NAME \
    --global \
    --quiet \
    2>/dev/null || echo "HTTPS forwarding rule not found"

# Delete HTTP forwarding rule
echo -e "${YELLOW}Deleting HTTP forwarding rule...${NC}"
gcloud compute forwarding-rules delete $FORWARDING_RULE_NAME \
    --global \
    --quiet \
    2>/dev/null || echo "HTTP forwarding rule not found"

# Delete HTTPS proxy
echo -e "${YELLOW}Deleting HTTPS target proxy...${NC}"
gcloud compute target-https-proxies delete $HTTPS_PROXY_NAME \
    --quiet \
    2>/dev/null || echo "HTTPS proxy not found"

# Delete HTTP proxy
echo -e "${YELLOW}Deleting HTTP target proxy...${NC}"
gcloud compute target-http-proxies delete $HTTP_PROXY_NAME \
    --quiet \
    2>/dev/null || echo "HTTP proxy not found"

# Delete URL map
echo -e "${YELLOW}Deleting URL map...${NC}"
gcloud compute url-maps delete $URL_MAP_NAME \
    --quiet \
    2>/dev/null || echo "URL map not found"

# Delete backend service
echo -e "${YELLOW}Deleting backend service...${NC}"
gcloud compute backend-services delete $BACKEND_SERVICE_NAME \
    --global \
    --quiet \
    2>/dev/null || echo "Backend service not found"

# Delete NEG
echo -e "${YELLOW}Deleting Serverless NEG...${NC}"
gcloud compute network-endpoint-groups delete $NEG_NAME \
    --region=$REGION \
    --quiet \
    2>/dev/null || echo "NEG not found"

# Delete Cloud Armor policy
echo -e "${YELLOW}Deleting Cloud Armor security policy...${NC}"
gcloud compute security-policies delete $ARMOR_POLICY_NAME \
    --quiet \
    2>/dev/null || echo "Security policy not found"

# Delete SSL certificates
echo -e "${YELLOW}Deleting SSL certificates...${NC}"
gcloud compute ssl-certificates delete $SSL_CERT_NAME \
    --quiet \
    2>/dev/null || echo "Managed SSL certificate not found"

gcloud compute ssl-certificates delete $SELF_SIGNED_CERT_NAME \
    --quiet \
    2>/dev/null || echo "Self-signed SSL certificate not found"

# Delete static IP
echo -e "${YELLOW}Deleting static IP address...${NC}"
gcloud compute addresses delete ${LB_NAME}-ip \
    --global \
    --quiet \
    2>/dev/null || echo "Static IP not found"

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Cleanup Complete!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}All Load Balancer and Cloud Armor resources have been deleted.${NC}"
echo -e "${YELLOW}Your Cloud Run service is still running.${NC}"
echo ""
echo -e "${YELLOW}To access your Cloud Run service directly:${NC}"
echo "gcloud run services describe gaig-pdf-website --region us-central1 --format 'value(status.url)'"
echo ""
