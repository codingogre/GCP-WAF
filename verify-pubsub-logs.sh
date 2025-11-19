#!/bin/bash

# Verify that WAF logs are flowing to Pub/Sub

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
WAF_TOPIC_NAME="waf-events"
ADMIN_TOPIC_NAME="waf-admin-events"
WAF_TEST_SUBSCRIPTION="waf-events-test-sub"
ADMIN_TEST_SUBSCRIPTION="waf-admin-events-test-sub"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Verifying WAF Logs in Pub/Sub${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Check if topics exist
echo -e "${YELLOW}Checking Pub/Sub topics...${NC}"
if ! gcloud pubsub topics describe $WAF_TOPIC_NAME &>/dev/null; then
    echo -e "${RED}Error: WAF topic '$WAF_TOPIC_NAME' not found${NC}"
    echo -e "${RED}Run ./setup-pubsub-logging.sh first${NC}"
    exit 1
fi
echo -e "${GREEN}✓ WAF events topic exists${NC}"

if ! gcloud pubsub topics describe $ADMIN_TOPIC_NAME &>/dev/null; then
    echo -e "${RED}Error: Admin topic '$ADMIN_TOPIC_NAME' not found${NC}"
    echo -e "${RED}Run ./setup-pubsub-logging.sh first${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Admin events topic exists${NC}"
echo ""

# Create temporary subscriptions for testing
echo -e "${YELLOW}Creating test subscriptions...${NC}"
gcloud pubsub subscriptions create $WAF_TEST_SUBSCRIPTION \
    --topic=$WAF_TOPIC_NAME \
    --ack-deadline=60 \
    2>/dev/null || echo -e "${BLUE}WAF test subscription already exists${NC}"

gcloud pubsub subscriptions create $ADMIN_TEST_SUBSCRIPTION \
    --topic=$ADMIN_TOPIC_NAME \
    --ack-deadline=60 \
    2>/dev/null || echo -e "${BLUE}Admin test subscription already exists${NC}"

echo ""
echo -e "${YELLOW}Checking WAF Events Topic...${NC}"
echo -e "${BLUE}Tip: Generate some traffic to see logs (./test-waf.sh)${NC}"
echo ""

# Try to pull WAF messages
WAF_MESSAGES=$(gcloud pubsub subscriptions pull $WAF_TEST_SUBSCRIPTION \
    --limit=5 \
    --format=json \
    --auto-ack 2>/dev/null || echo "[]")

WAF_MESSAGE_COUNT=$(echo "$WAF_MESSAGES" | jq '. | length' 2>/dev/null || echo "0")

if [ "$WAF_MESSAGE_COUNT" -gt 0 ]; then
    echo -e "${GREEN}✓ SUCCESS! Found $WAF_MESSAGE_COUNT WAF event messages${NC}"
    echo ""
    echo -e "${YELLOW}Sample WAF log entry:${NC}"
    echo "$WAF_MESSAGES" | jq '.[0].message.data' | sed 's/"//g' | base64 -d 2>/dev/null | jq '.' || echo "Unable to decode"
else
    echo -e "${YELLOW}No WAF event messages found yet${NC}"
    echo -e "${YELLOW}Generate traffic: curl http://YOUR_LB_IP or ./test-waf.sh${NC}"
fi

echo ""
echo -e "${YELLOW}Checking Admin Events Topic...${NC}"
echo -e "${BLUE}Tip: Modify a Cloud Armor policy to see admin events${NC}"
echo ""

# Try to pull Admin messages
ADMIN_MESSAGES=$(gcloud pubsub subscriptions pull $ADMIN_TEST_SUBSCRIPTION \
    --limit=5 \
    --format=json \
    --auto-ack 2>/dev/null || echo "[]")

ADMIN_MESSAGE_COUNT=$(echo "$ADMIN_MESSAGES" | jq '. | length' 2>/dev/null || echo "0")

if [ "$ADMIN_MESSAGE_COUNT" -gt 0 ]; then
    echo -e "${GREEN}✓ SUCCESS! Found $ADMIN_MESSAGE_COUNT admin event messages${NC}"
    echo ""
    echo -e "${YELLOW}Sample admin log entry:${NC}"
    echo "$ADMIN_MESSAGES" | jq '.[0].message.data' | sed 's/"//g' | base64 -d 2>/dev/null | jq '.' || echo "Unable to decode"
else
    echo -e "${YELLOW}No admin event messages found yet${NC}"
    echo -e "${YELLOW}Run ./add-rate-limiting.sh to generate admin events${NC}"
fi

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Verification Complete${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${YELLOW}Topics:${NC}"
echo "WAF Events: projects/$PROJECT_ID/topics/$WAF_TOPIC_NAME"
echo "Admin Events: projects/$PROJECT_ID/topics/$ADMIN_TOPIC_NAME"
echo ""
echo -e "${YELLOW}To monitor messages continuously:${NC}"
echo "gcloud pubsub subscriptions pull $WAF_TEST_SUBSCRIPTION --limit=10 --auto-ack"
echo "gcloud pubsub subscriptions pull $ADMIN_TEST_SUBSCRIPTION --limit=10 --auto-ack"
echo ""
echo -e "${YELLOW}To delete test subscriptions:${NC}"
echo "gcloud pubsub subscriptions delete $WAF_TEST_SUBSCRIPTION"
echo "gcloud pubsub subscriptions delete $ADMIN_TEST_SUBSCRIPTION"
echo ""
