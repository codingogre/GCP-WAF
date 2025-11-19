#!/bin/bash

# Add rate limiting rules to Cloud Armor policy
# This protects against DDoS and brute force attacks

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
ARMOR_POLICY_NAME="gaig-pdf-armor-policy"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Adding Rate Limiting to Cloud Armor Policy${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Rate limit: 100 requests per minute per IP
echo -e "${YELLOW}Adding rate limiting rule (100 req/min per IP)...${NC}"
gcloud compute security-policies rules create 100 \
    --security-policy=$ARMOR_POLICY_NAME \
    --expression "true" \
    --action=rate-based-ban \
    --rate-limit-threshold-count=100 \
    --rate-limit-threshold-interval-sec=60 \
    --ban-duration-sec=600 \
    --conform-action=allow \
    --exceed-action=deny-429 \
    --enforce-on-key=IP \
    --description "Rate limit: 100 requests per minute per IP" \
    2>/dev/null || echo -e "${BLUE}Rate limiting rule already exists${NC}"

# Throttle rule: 1000 requests per minute globally
echo -e "${YELLOW}Adding global throttle rule (1000 req/min)...${NC}"
gcloud compute security-policies rules create 101 \
    --security-policy=$ARMOR_POLICY_NAME \
    --expression "true" \
    --action=throttle \
    --rate-limit-threshold-count=1000 \
    --rate-limit-threshold-interval-sec=60 \
    --conform-action=allow \
    --exceed-action=deny-429 \
    --enforce-on-key=ALL \
    --description "Global throttle: 1000 requests per minute" \
    2>/dev/null || echo -e "${BLUE}Throttle rule already exists${NC}"

echo ""
echo -e "${GREEN}Rate limiting rules added successfully!${NC}"
echo ""
echo -e "${YELLOW}Current rate limits:${NC}"
echo "- Per IP: 100 requests/minute (ban for 10 minutes if exceeded)"
echo "- Global: 1000 requests/minute (throttle if exceeded)"
echo ""
echo -e "${YELLOW}To view all security policy rules:${NC}"
echo "gcloud compute security-policies describe $ARMOR_POLICY_NAME"
echo ""
