#!/bin/bash

# Setup HTTP(S) Load Balancer with Cloud Armor for Cloud Run
# This script creates:
# 1. Serverless NEG pointing to Cloud Run
# 2. HTTP(S) Load Balancer with backend service
# 3. Cloud Armor security policy with WAF rules

set -e

# Configuration (matching your deploy.sh)
PROJECT_ID="primal-carport-153214"
SERVICE_NAME="gaig-pdf-website"
REGION="us-central1"

# Load Balancer configuration
LB_NAME="gaig-pdf-lb"
NEG_NAME="gaig-pdf-neg"
BACKEND_SERVICE_NAME="gaig-pdf-backend"
URL_MAP_NAME="gaig-pdf-url-map"
HTTP_PROXY_NAME="gaig-pdf-http-proxy"
HTTPS_PROXY_NAME="gaig-pdf-https-proxy"
FORWARDING_RULE_NAME="gaig-pdf-http-rule"
FORWARDING_RULE_HTTPS_NAME="gaig-pdf-https-rule"
ARMOR_POLICY_NAME="gaig-pdf-armor-policy"
SSL_CERT_NAME="gaig-pdf-ssl-cert"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Setting up HTTP(S) Load Balancer + Cloud Armor for Cloud Run${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
echo -e "${YELLOW}Setting GCP project...${NC}"
gcloud config set project $PROJECT_ID

# Enable required APIs
echo -e "${YELLOW}Enabling required APIs...${NC}"
gcloud services enable compute.googleapis.com
gcloud services enable run.googleapis.com

# Get Cloud Run service URL
echo -e "${YELLOW}Getting Cloud Run service details...${NC}"
CLOUD_RUN_URL=$(gcloud run services describe $SERVICE_NAME \
    --region $REGION \
    --format 'value(status.url)' 2>/dev/null || echo "")

if [ -z "$CLOUD_RUN_URL" ]; then
    echo -e "${RED}Error: Cloud Run service '$SERVICE_NAME' not found in region '$REGION'${NC}"
    echo -e "${RED}Please deploy your Cloud Run service first using deploy.sh${NC}"
    exit 1
fi

echo -e "${GREEN}Found Cloud Run service: $CLOUD_RUN_URL${NC}"

# Create Serverless NEG
echo -e "${YELLOW}Creating Serverless Network Endpoint Group...${NC}"
gcloud compute network-endpoint-groups create $NEG_NAME \
    --region=$REGION \
    --network-endpoint-type=serverless \
    --cloud-run-service=$SERVICE_NAME \
    2>/dev/null || echo -e "${BLUE}NEG already exists, continuing...${NC}"

# Create basic Cloud Armor policy
echo -e "${YELLOW}Creating Cloud Armor security policy...${NC}"
gcloud compute security-policies create $ARMOR_POLICY_NAME \
    --description "Cloud Armor policy for GAIC PDF Website" \
    2>/dev/null || echo -e "${BLUE}Security policy already exists, continuing...${NC}"

# Add default rule to allow traffic (priority 2147483647 is default)
echo -e "${YELLOW}Configuring Cloud Armor default rule...${NC}"
gcloud compute security-policies rules update 2147483647 \
    --security-policy $ARMOR_POLICY_NAME \
    --action "allow"

# Add OWASP Top 10 protection rules
# Priority mapping (for log analysis):
# 1000 = SQL Injection
# 1100 = XSS (Cross-Site Scripting)
# 1200 = LFI (Local File Inclusion)
# 1300 = RCE (Remote Code Execution)
# 1400 = RFI (Remote File Inclusion)
# 1500 = Method Enforcement
# 1600 = Scanner Detection
# 1700 = Protocol Attacks
# 1800 = PHP Injection
# 1900 = Session Fixation
echo -e "${YELLOW}Adding OWASP Top 10 WAF rules with distinct priorities...${NC}"

# Block SQL injection attempts - Priority 1000
gcloud compute security-policies rules create 1000 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('sqli-v33-stable')" \
    --action "deny-403" \
    --description "SQLI: SQL injection attacks" \
    2>/dev/null || echo -e "${BLUE}SQL injection rule already exists${NC}"

# Block XSS attempts - Priority 1100
gcloud compute security-policies rules create 1100 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('xss-v33-stable')" \
    --action "deny-403" \
    --description "XSS: Cross-site scripting attacks" \
    2>/dev/null || echo -e "${BLUE}XSS rule already exists${NC}"

# Block Local File Inclusion (LFI) attempts - Priority 1200
gcloud compute security-policies rules create 1200 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('lfi-v33-stable')" \
    --action "deny-403" \
    --description "LFI: Local file inclusion attacks" \
    2>/dev/null || echo -e "${BLUE}LFI rule already exists${NC}"

# Block Remote Code Execution (RCE) attempts - Priority 1300
gcloud compute security-policies rules create 1300 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('rce-v33-stable')" \
    --action "deny-403" \
    --description "RCE: Remote code execution attacks" \
    2>/dev/null || echo -e "${BLUE}RCE rule already exists${NC}"

# Block Remote File Inclusion (RFI) attempts - Priority 1400
gcloud compute security-policies rules create 1400 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('rfi-v33-stable')" \
    --action "deny-403" \
    --description "RFI: Remote file inclusion attacks" \
    2>/dev/null || echo -e "${BLUE}RFI rule already exists${NC}"

# Block Method Enforcement - Priority 1500
gcloud compute security-policies rules create 1500 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('methodenforcement-v33-stable')" \
    --action "deny-403" \
    --description "METHOD: Invalid HTTP methods" \
    2>/dev/null || echo -e "${BLUE}Method enforcement rule already exists${NC}"

# Block Scanner Detection - Priority 1600
gcloud compute security-policies rules create 1600 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('scannerdetection-v33-stable')" \
    --action "deny-403" \
    --description "SCANNER: Security scanner detection" \
    2>/dev/null || echo -e "${BLUE}Scanner detection rule already exists${NC}"

# Block Protocol Attacks - Priority 1700
gcloud compute security-policies rules create 1700 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('protocolattack-v33-stable')" \
    --action "deny-403" \
    --description "PROTOCOL: Protocol-level attacks" \
    2>/dev/null || echo -e "${BLUE}Protocol attack rule already exists${NC}"

# Block PHP Injection - Priority 1800
gcloud compute security-policies rules create 1800 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('php-v33-stable')" \
    --action "deny-403" \
    --description "PHP: PHP injection attacks" \
    2>/dev/null || echo -e "${BLUE}PHP injection rule already exists${NC}"

# Block Session Fixation - Priority 1900
gcloud compute security-policies rules create 1900 \
    --security-policy $ARMOR_POLICY_NAME \
    --expression "evaluatePreconfiguredExpr('sessionfixation-v33-stable')" \
    --action "deny-403" \
    --description "SESSION: Session fixation attacks" \
    2>/dev/null || echo -e "${BLUE}Session fixation rule already exists${NC}"

# Create backend service (without protocol - defaults to HTTP which works with serverless NEGs)
echo -e "${YELLOW}Creating backend service...${NC}"
gcloud compute backend-services create $BACKEND_SERVICE_NAME \
    --global \
    --load-balancing-scheme=EXTERNAL_MANAGED \
    2>/dev/null || echo -e "${BLUE}Backend service already exists, continuing...${NC}"

# Add NEG to backend service
echo -e "${YELLOW}Adding NEG to backend service...${NC}"
gcloud compute backend-services add-backend $BACKEND_SERVICE_NAME \
    --global \
    --network-endpoint-group=$NEG_NAME \
    --network-endpoint-group-region=$REGION \
    2>/dev/null || echo -e "${BLUE}Backend already added, continuing...${NC}"

# Attach Cloud Armor security policy to backend service
echo -e "${YELLOW}Attaching Cloud Armor security policy to backend service...${NC}"
gcloud compute backend-services update $BACKEND_SERVICE_NAME \
    --global \
    --security-policy=$ARMOR_POLICY_NAME \
    2>/dev/null || echo -e "${BLUE}Security policy already attached${NC}"

# Enable logging on backend service
echo -e "${YELLOW}Enabling logging on backend service...${NC}"
gcloud compute backend-services update $BACKEND_SERVICE_NAME \
    --global \
    --enable-logging \
    --logging-sample-rate=1.0 \
    2>/dev/null || echo -e "${BLUE}Logging already enabled${NC}"

# Create URL map
echo -e "${YELLOW}Creating URL map...${NC}"
gcloud compute url-maps create $URL_MAP_NAME \
    --default-service=$BACKEND_SERVICE_NAME \
    2>/dev/null || echo -e "${BLUE}URL map already exists, continuing...${NC}"

# Create HTTP proxy
echo -e "${YELLOW}Creating HTTP target proxy...${NC}"
gcloud compute target-http-proxies create $HTTP_PROXY_NAME \
    --url-map=$URL_MAP_NAME \
    2>/dev/null || echo -e "${BLUE}HTTP proxy already exists, continuing...${NC}"

# Reserve static IP address
echo -e "${YELLOW}Reserving static IP address...${NC}"
gcloud compute addresses create ${LB_NAME}-ip \
    --ip-version=IPV4 \
    --global \
    2>/dev/null || echo -e "${BLUE}IP address already reserved, continuing...${NC}"

LB_IP=$(gcloud compute addresses describe ${LB_NAME}-ip --global --format="get(address)")
echo -e "${GREEN}Load Balancer IP: $LB_IP${NC}"

# Create forwarding rule (HTTP)
echo -e "${YELLOW}Creating HTTP forwarding rule...${NC}"
gcloud compute forwarding-rules create $FORWARDING_RULE_NAME \
    --global \
    --target-http-proxy=$HTTP_PROXY_NAME \
    --address=${LB_NAME}-ip \
    --ports=80 \
    2>/dev/null || echo -e "${BLUE}HTTP forwarding rule already exists, continuing...${NC}"

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Setup Complete!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}Load Balancer IP Address: $LB_IP${NC}"
echo -e "${YELLOW}Access your application at: http://$LB_IP${NC}"
echo ""
echo -e "${BLUE}Note: It may take 5-10 minutes for the load balancer to be fully operational.${NC}"
echo ""
echo -e "${YELLOW}To set up HTTPS with SSL certificate:${NC}"
echo "1. Point your domain to IP: $LB_IP"
echo "2. Run: ./setup-ssl.sh yourdomain.com"
echo ""
echo -e "${YELLOW}To view Cloud Armor logs:${NC}"
echo "gcloud logging read 'resource.type=\"http_load_balancer\"' --limit 50 --format json"
echo ""
echo -e "${YELLOW}To test WAF protection:${NC}"
echo "curl -i \"http://$LB_IP/?id=1' OR '1'='1\" (should be blocked - SQL injection)"
echo "curl -i \"http://$LB_IP/?q=<script>alert('xss')</script>\" (should be blocked - XSS)"
echo ""
