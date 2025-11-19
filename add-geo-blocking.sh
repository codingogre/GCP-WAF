#!/bin/bash

# Add geographical blocking to Cloud Armor policy
# Usage: ./add-geo-blocking.sh

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
ARMOR_POLICY_NAME="gaig-pdf-armor-policy"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Adding Geo-blocking to Cloud Armor Policy${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

echo -e "${YELLOW}This script will help you block or allow specific countries.${NC}"
echo ""
echo -e "${BLUE}Example use cases:${NC}"
echo "1. Block high-risk countries (common for US-only services)"
echo "2. Allow only specific countries (whitelist approach)"
echo ""

# Example: Block known high-risk countries for web attacks
# You can customize this list based on your needs
echo -e "${YELLOW}Option 1: Block high-risk countries${NC}"
echo "This will block traffic from countries commonly associated with attacks"
echo ""
echo "Countries to block: CN (China), RU (Russia), KP (North Korea), IR (Iran)"
read -p "Apply this rule? (y/n): " APPLY_BLOCK

if [ "$APPLY_BLOCK" = "y" ]; then
    echo -e "${YELLOW}Blocking high-risk countries...${NC}"
    gcloud compute security-policies rules create 200 \
        --security-policy=$ARMOR_POLICY_NAME \
        --expression "origin.region_code == 'CN' || origin.region_code == 'RU' || origin.region_code == 'KP' || origin.region_code == 'IR'" \
        --action "deny-403" \
        --description "Block high-risk countries" \
        2>/dev/null || echo -e "${BLUE}Geo-blocking rule already exists${NC}"
    echo -e "${GREEN}High-risk countries blocked!${NC}"
fi

echo ""
echo -e "${YELLOW}Option 2: Allow only US traffic (block all other countries)${NC}"
read -p "Apply US-only rule? (y/n): " APPLY_US_ONLY

if [ "$APPLY_US_ONLY" = "y" ]; then
    echo -e "${YELLOW}Allowing only US traffic...${NC}"
    gcloud compute security-policies rules create 201 \
        --security-policy=$ARMOR_POLICY_NAME \
        --expression "origin.region_code != 'US'" \
        --action "deny-403" \
        --description "Allow only US traffic" \
        2>/dev/null || echo -e "${BLUE}US-only rule already exists${NC}"
    echo -e "${GREEN}US-only access enabled!${NC}"
fi

echo ""
echo -e "${GREEN}Geo-blocking configuration complete!${NC}"
echo ""
echo -e "${YELLOW}To view all security policy rules:${NC}"
echo "gcloud compute security-policies describe $ARMOR_POLICY_NAME"
echo ""
echo -e "${BLUE}Note: Country codes use ISO 3166-1 alpha-2 format${NC}"
echo "Common codes: US, GB, CA, AU, DE, FR, JP, etc."
echo ""
echo -e "${YELLOW}To add custom geo-blocking rules manually:${NC}"
echo "gcloud compute security-policies rules create PRIORITY \\"
echo "  --security-policy=$ARMOR_POLICY_NAME \\"
echo "  --expression \"origin.region_code == 'XX'\" \\"
echo "  --action deny-403 \\"
echo "  --description \"Block country XX\""
echo ""
