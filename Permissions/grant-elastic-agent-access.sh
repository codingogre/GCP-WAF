#!/bin/bash

# Grant elastic-agent VM access to Pub/Sub topics
# This allows the Elastic Agent to subscribe and receive messages from WAF topics

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
WAF_TOPIC_NAME="waf-events"
ADMIN_TOPIC_NAME="waf-admin-events"
ELASTIC_AGENT_VM="elastic-agent"
ZONE="us-central1-a"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Grant Elastic Agent VM Access to Pub/Sub Topics${NC}"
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

# Grant subscriber access to waf-events topic
echo -e "${YELLOW}Granting subscriber access to $WAF_TOPIC_NAME topic...${NC}"
gcloud pubsub topics add-iam-policy-binding $WAF_TOPIC_NAME \
    --member="serviceAccount:$SERVICE_ACCOUNT" \
    --role="roles/pubsub.subscriber"

echo -e "${GREEN}✓ Granted subscriber access to $WAF_TOPIC_NAME${NC}"
echo ""

# Grant subscriber access to waf-admin-events topic
echo -e "${YELLOW}Granting subscriber access to $ADMIN_TOPIC_NAME topic...${NC}"
gcloud pubsub topics add-iam-policy-binding $ADMIN_TOPIC_NAME \
    --member="serviceAccount:$SERVICE_ACCOUNT" \
    --role="roles/pubsub.subscriber"

echo -e "${GREEN}✓ Granted subscriber access to $ADMIN_TOPIC_NAME${NC}"
echo ""

# Verify permissions
echo -e "${YELLOW}Verifying permissions...${NC}"
echo ""
echo -e "${BLUE}Permissions on $WAF_TOPIC_NAME:${NC}"
gcloud pubsub topics get-iam-policy $WAF_TOPIC_NAME \
    --flatten="bindings[].members" \
    --filter="bindings.members:$SERVICE_ACCOUNT" \
    --format="table(bindings.role)"

echo ""
echo -e "${BLUE}Permissions on $ADMIN_TOPIC_NAME:${NC}"
gcloud pubsub topics get-iam-policy $ADMIN_TOPIC_NAME \
    --flatten="bindings[].members" \
    --filter="bindings.members:$SERVICE_ACCOUNT" \
    --format="table(bindings.role)"

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Access Granted Successfully!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}elastic-agent VM can now:${NC}"
echo -e "${GREEN}  ✓ Subscribe to WAF events topic${NC}"
echo -e "${GREEN}  ✓ Subscribe to admin events topic${NC}"
echo -e "${GREEN}  ✓ Receive and acknowledge messages${NC}"
echo ""
echo -e "${YELLOW}Configure your Elastic Agent with:${NC}"
echo "  Project ID: $PROJECT_ID"
echo "  WAF Events Topic: $WAF_TOPIC_NAME"
echo "  Admin Events Topic: $ADMIN_TOPIC_NAME"
echo ""
