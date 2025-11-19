#!/bin/bash

# Grant elastic-agent VM access to Pub/Sub subscriptions
# This allows the Elastic Agent to pull and acknowledge messages

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
WAF_SUBSCRIPTION="elastic-waf-events"
ADMIN_SUBSCRIPTION="elastic-waf-admin-events"
ELASTIC_AGENT_VM="elastic-agent"
ZONE="us-central1-a"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Grant Elastic Agent VM Access to Pub/Sub Subscriptions${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Get the service account for elastic-agent VM
echo -e "${YELLOW}Getting elastic-agent VM service account...${NC}"
SERVICE_ACCOUNT=$(gcloud compute instances describe $ELASTIC_AGENT_VM \
    --zone=$ZONE \
    --format="value(serviceAccounts[0].email)" 2>&1)

if [ -z "$SERVICE_ACCOUNT" ]; then
    echo -e "${RED}Error: Could not find elastic-agent VM or its service account${NC}"
    echo -e "${RED}Make sure the VM exists in zone $ZONE${NC}"
    exit 1
fi

echo -e "${GREEN}Found service account: $SERVICE_ACCOUNT${NC}"
echo ""

# Check if subscriptions exist
echo -e "${YELLOW}Checking if subscriptions exist...${NC}"
if ! gcloud pubsub subscriptions describe $WAF_SUBSCRIPTION &>/dev/null; then
    echo -e "${RED}Error: Subscription $WAF_SUBSCRIPTION not found${NC}"
    exit 1
fi
if ! gcloud pubsub subscriptions describe $ADMIN_SUBSCRIPTION &>/dev/null; then
    echo -e "${RED}Error: Subscription $ADMIN_SUBSCRIPTION not found${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Both subscriptions exist${NC}"
echo ""

# Grant subscriber role on elastic-waf-events subscription
echo -e "${YELLOW}Granting subscriber access to $WAF_SUBSCRIPTION subscription...${NC}"
gcloud pubsub subscriptions add-iam-policy-binding $WAF_SUBSCRIPTION \
    --member="serviceAccount:$SERVICE_ACCOUNT" \
    --role="roles/pubsub.subscriber"

echo -e "${GREEN}✓ Granted access to $WAF_SUBSCRIPTION${NC}"
echo ""

# Grant subscriber role on elastic-waf-admin-events subscription
echo -e "${YELLOW}Granting subscriber access to $ADMIN_SUBSCRIPTION subscription...${NC}"
gcloud pubsub subscriptions add-iam-policy-binding $ADMIN_SUBSCRIPTION \
    --member="serviceAccount:$SERVICE_ACCOUNT" \
    --role="roles/pubsub.subscriber"

echo -e "${GREEN}✓ Granted access to $ADMIN_SUBSCRIPTION${NC}"
echo ""

# Verify permissions
echo -e "${YELLOW}Verifying permissions...${NC}"
echo ""
echo -e "${BLUE}Permissions on $WAF_SUBSCRIPTION:${NC}"
gcloud pubsub subscriptions get-iam-policy $WAF_SUBSCRIPTION \
    --flatten="bindings[].members" \
    --filter="bindings.members:$SERVICE_ACCOUNT" \
    --format="table(bindings.role)" 2>/dev/null || echo "No permissions found"

echo ""
echo -e "${BLUE}Permissions on $ADMIN_SUBSCRIPTION:${NC}"
gcloud pubsub subscriptions get-iam-policy $ADMIN_SUBSCRIPTION \
    --flatten="bindings[].members" \
    --filter="bindings.members:$SERVICE_ACCOUNT" \
    --format="table(bindings.role)" 2>/dev/null || echo "No permissions found"

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Subscription Access Granted Successfully!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}elastic-agent VM can now:${NC}"
echo -e "${GREEN}  ✓ Pull messages from $WAF_SUBSCRIPTION${NC}"
echo -e "${GREEN}  ✓ Pull messages from $ADMIN_SUBSCRIPTION${NC}"
echo -e "${GREEN}  ✓ Acknowledge messages${NC}"
echo ""
echo -e "${YELLOW}Elastic Agent Configuration:${NC}"
echo "  Project ID: $PROJECT_ID"
echo "  WAF Events Subscription: $WAF_SUBSCRIPTION"
echo "  Admin Events Subscription: $ADMIN_SUBSCRIPTION"
echo ""
