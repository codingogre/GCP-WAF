#!/bin/bash

# Configure Cloud Armor/Load Balancer logs to stream to Pub/Sub
# This creates a log sink that publishes WAF logs to a Pub/Sub topic

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
WAF_TOPIC_NAME="waf-events"
ADMIN_TOPIC_NAME="waf-admin-events"
WAF_SINK_NAME="waf-events-sink"
ADMIN_SINK_NAME="waf-admin-events-sink"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Configure WAF Logs to Pub/Sub${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Enable required APIs
echo -e "${YELLOW}Enabling required APIs...${NC}"
gcloud services enable pubsub.googleapis.com
gcloud services enable logging.googleapis.com

# Create Pub/Sub topics
echo -e "${YELLOW}Creating Pub/Sub topic for WAF events: $WAF_TOPIC_NAME...${NC}"
gcloud pubsub topics create $WAF_TOPIC_NAME 2>/dev/null || echo -e "${BLUE}WAF topic already exists${NC}"

echo -e "${YELLOW}Creating Pub/Sub topic for admin events: $ADMIN_TOPIC_NAME...${NC}"
gcloud pubsub topics create $ADMIN_TOPIC_NAME 2>/dev/null || echo -e "${BLUE}Admin topic already exists${NC}"

echo ""

# Create log sink for WAF events (requests where security policy was enforced)
echo -e "${YELLOW}Creating log sink for WAF events...${NC}"
WAF_LOG_FILTER='resource.type="http_load_balancer" AND jsonPayload.enforcedSecurityPolicy.name!=""'

gcloud logging sinks create $WAF_SINK_NAME \
    pubsub.googleapis.com/projects/$PROJECT_ID/topics/$WAF_TOPIC_NAME \
    --log-filter="$WAF_LOG_FILTER" \
    2>/dev/null || echo -e "${BLUE}WAF sink already exists, updating...${NC}"

# Update WAF sink if it already exists
gcloud logging sinks update $WAF_SINK_NAME \
    pubsub.googleapis.com/projects/$PROJECT_ID/topics/$WAF_TOPIC_NAME \
    --log-filter="$WAF_LOG_FILTER" \
    2>/dev/null || true

# Get the service account created by the WAF sink
echo -e "${YELLOW}Getting WAF sink service account...${NC}"
WAF_SINK_SERVICE_ACCOUNT=$(gcloud logging sinks describe $WAF_SINK_NAME --format="value(writerIdentity)")
echo -e "${GREEN}WAF sink service account: $WAF_SINK_SERVICE_ACCOUNT${NC}"

# Grant publish permission to the WAF sink service account
echo -e "${YELLOW}Granting Pub/Sub publish permissions for WAF topic...${NC}"
gcloud pubsub topics add-iam-policy-binding $WAF_TOPIC_NAME \
    --member="$WAF_SINK_SERVICE_ACCOUNT" \
    --role="roles/pubsub.publisher"

echo ""

# Create log sink for administrative events
echo -e "${YELLOW}Creating log sink for administrative events...${NC}"
ADMIN_LOG_FILTER='logName:"cloudaudit.googleapis.com" AND protoPayload.serviceName="compute.googleapis.com" AND protoPayload.resourceName=~"securityPolicies"'

gcloud logging sinks create $ADMIN_SINK_NAME \
    pubsub.googleapis.com/projects/$PROJECT_ID/topics/$ADMIN_TOPIC_NAME \
    --log-filter="$ADMIN_LOG_FILTER" \
    2>/dev/null || echo -e "${BLUE}Admin sink already exists, updating...${NC}"

# Update admin sink if it already exists
gcloud logging sinks update $ADMIN_SINK_NAME \
    pubsub.googleapis.com/projects/$PROJECT_ID/topics/$ADMIN_TOPIC_NAME \
    --log-filter="$ADMIN_LOG_FILTER" \
    2>/dev/null || true

# Get the service account created by the admin sink
echo -e "${YELLOW}Getting admin sink service account...${NC}"
ADMIN_SINK_SERVICE_ACCOUNT=$(gcloud logging sinks describe $ADMIN_SINK_NAME --format="value(writerIdentity)")
echo -e "${GREEN}Admin sink service account: $ADMIN_SINK_SERVICE_ACCOUNT${NC}"

# Grant publish permission to the admin sink service account
echo -e "${YELLOW}Granting Pub/Sub publish permissions for admin topic...${NC}"
gcloud pubsub topics add-iam-policy-binding $ADMIN_TOPIC_NAME \
    --member="$ADMIN_SINK_SERVICE_ACCOUNT" \
    --role="roles/pubsub.publisher"

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Setup Complete!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${GREEN}WAF Events Topic: projects/$PROJECT_ID/topics/$WAF_TOPIC_NAME${NC}"
echo -e "${GREEN}WAF Events Sink: $WAF_SINK_NAME${NC}"
echo ""
echo -e "${GREEN}Admin Events Topic: projects/$PROJECT_ID/topics/$ADMIN_TOPIC_NAME${NC}"
echo -e "${GREEN}Admin Events Sink: $ADMIN_SINK_NAME${NC}"
echo ""
echo -e "${YELLOW}Cloud Armor logs are now streaming to separate Pub/Sub topics:${NC}"
echo -e "${BLUE}1. WAF Events (blocked/allowed requests) → $WAF_TOPIC_NAME${NC}"
echo -e "${BLUE}2. Administrative actions (policy changes) → $ADMIN_TOPIC_NAME${NC}"
echo ""
echo -e "${YELLOW}WAF Log Filter:${NC}"
echo "$WAF_LOG_FILTER"
echo ""
echo -e "${YELLOW}Admin Log Filter:${NC}"
echo "$ADMIN_LOG_FILTER"
echo ""
echo -e "${YELLOW}To verify logs are flowing:${NC}"
echo "./verify-pubsub-logs.sh"
echo ""
echo -e "${YELLOW}To create subscriptions:${NC}"
echo "gcloud pubsub subscriptions create waf-events-sub --topic=$WAF_TOPIC_NAME"
echo "gcloud pubsub subscriptions create waf-admin-events-sub --topic=$ADMIN_TOPIC_NAME"
echo ""
echo -e "${YELLOW}To pull messages:${NC}"
echo "gcloud pubsub subscriptions pull waf-events-sub --limit=10 --auto-ack"
echo "gcloud pubsub subscriptions pull waf-admin-events-sub --limit=10 --auto-ack"
echo ""
