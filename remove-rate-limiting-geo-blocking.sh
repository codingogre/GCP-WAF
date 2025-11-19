#!/bin/bash

# Remove rate limiting and geo-blocking rules from Cloud Armor policy
# This deletes rules added by add-rate-limiting.sh and add-geo-blocking.sh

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
echo -e "${GREEN}Remove Rate Limiting and Geo-blocking Rules${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Check which rules exist
echo -e "${YELLOW}Checking for rate limiting and geo-blocking rules...${NC}"
echo ""

# Check for rate limiting rules (priorities 100, 101)
RATE_LIMIT_100=$(gcloud compute security-policies rules describe 100 \
    --security-policy=$ARMOR_POLICY_NAME \
    --format="value(priority)" 2>/dev/null || echo "")

RATE_LIMIT_101=$(gcloud compute security-policies rules describe 101 \
    --security-policy=$ARMOR_POLICY_NAME \
    --format="value(priority)" 2>/dev/null || echo "")

# Check for geo-blocking rules (priorities 200, 201)
GEO_BLOCK_200=$(gcloud compute security-policies rules describe 200 \
    --security-policy=$ARMOR_POLICY_NAME \
    --format="value(priority)" 2>/dev/null || echo "")

GEO_BLOCK_201=$(gcloud compute security-policies rules describe 201 \
    --security-policy=$ARMOR_POLICY_NAME \
    --format="value(priority)" 2>/dev/null || echo "")

# Count rules to delete
RULES_FOUND=0
[ -n "$RATE_LIMIT_100" ] && ((RULES_FOUND++))
[ -n "$RATE_LIMIT_101" ] && ((RULES_FOUND++))
[ -n "$GEO_BLOCK_200" ] && ((RULES_FOUND++))
[ -n "$GEO_BLOCK_201" ] && ((RULES_FOUND++))

if [ "$RULES_FOUND" -eq 0 ]; then
    echo -e "${YELLOW}No rate limiting or geo-blocking rules found.${NC}"
    echo -e "${YELLOW}Nothing to delete.${NC}"
    echo ""
    exit 0
fi

echo -e "${YELLOW}Found $RULES_FOUND rule(s) to delete:${NC}"
[ -n "$RATE_LIMIT_100" ] && echo "  - Priority 100: Rate limiting (100 req/min per IP)"
[ -n "$RATE_LIMIT_101" ] && echo "  - Priority 101: Global throttle (1000 req/min)"
[ -n "$GEO_BLOCK_200" ] && echo "  - Priority 200: Block high-risk countries"
[ -n "$GEO_BLOCK_201" ] && echo "  - Priority 201: US-only access"
echo ""

read -p "Delete these rules? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Deletion cancelled."
    exit 0
fi

echo ""
echo -e "${YELLOW}Deleting rules...${NC}"

# Delete rate limiting rule (priority 100)
if [ -n "$RATE_LIMIT_100" ]; then
    echo -e "${YELLOW}Deleting rate limiting rule (priority 100)...${NC}"
    gcloud compute security-policies rules delete 100 \
        --security-policy=$ARMOR_POLICY_NAME \
        --quiet 2>/dev/null && echo -e "${GREEN}✓ Deleted priority 100${NC}" || echo -e "${RED}Failed to delete priority 100${NC}"
fi

# Delete throttle rule (priority 101)
if [ -n "$RATE_LIMIT_101" ]; then
    echo -e "${YELLOW}Deleting global throttle rule (priority 101)...${NC}"
    gcloud compute security-policies rules delete 101 \
        --security-policy=$ARMOR_POLICY_NAME \
        --quiet 2>/dev/null && echo -e "${GREEN}✓ Deleted priority 101${NC}" || echo -e "${RED}Failed to delete priority 101${NC}"
fi

# Delete geo-blocking rule (priority 200)
if [ -n "$GEO_BLOCK_200" ]; then
    echo -e "${YELLOW}Deleting geo-blocking rule (priority 200)...${NC}"
    gcloud compute security-policies rules delete 200 \
        --security-policy=$ARMOR_POLICY_NAME \
        --quiet 2>/dev/null && echo -e "${GREEN}✓ Deleted priority 200${NC}" || echo -e "${RED}Failed to delete priority 200${NC}"
fi

# Delete US-only rule (priority 201)
if [ -n "$GEO_BLOCK_201" ]; then
    echo -e "${YELLOW}Deleting US-only rule (priority 201)...${NC}"
    gcloud compute security-policies rules delete 201 \
        --security-policy=$ARMOR_POLICY_NAME \
        --quiet 2>/dev/null && echo -e "${GREEN}✓ Deleted priority 201${NC}" || echo -e "${RED}Failed to delete priority 201${NC}"
fi

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Deletion Complete!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}Removed all rate limiting and geo-blocking rules${NC}"
echo -e "${YELLOW}OWASP Top 10 protection rules remain active${NC}"
echo ""
echo -e "${YELLOW}To view remaining rules:${NC}"
echo "gcloud compute security-policies describe $ARMOR_POLICY_NAME"
echo ""
