#!/bin/bash

# View Cloud Armor and Load Balancer logs

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
ARMOR_POLICY_NAME="gaig-pdf-armor-policy"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Cloud Armor & Load Balancer Logs${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

echo -e "${YELLOW}Select log view:${NC}"
echo "1. All Load Balancer requests (last 50)"
echo "2. Blocked requests only (Cloud Armor)"
echo "3. Rate limited requests"
echo "4. Requests by country"
echo "5. Last 100 requests (detailed)"
echo ""
read -p "Enter choice (1-5): " CHOICE

case $CHOICE in
    1)
        echo -e "${BLUE}Fetching all Load Balancer requests...${NC}"
        gcloud logging read 'resource.type="http_load_balancer"' \
            --limit 50 \
            --format="table(timestamp, httpRequest.requestMethod, httpRequest.requestUrl, httpRequest.status, httpRequest.remoteIp)"
        ;;
    2)
        echo -e "${BLUE}Fetching blocked requests...${NC}"
        gcloud logging read "resource.type=\"http_load_balancer\" AND jsonPayload.enforcedSecurityPolicy.name=\"$ARMOR_POLICY_NAME\" AND httpRequest.status>=400" \
            --limit 50 \
            --format="table(timestamp, httpRequest.requestMethod, httpRequest.requestUrl, httpRequest.status, httpRequest.remoteIp, jsonPayload.enforcedSecurityPolicy.outcome)"
        ;;
    3)
        echo -e "${BLUE}Fetching rate limited requests...${NC}"
        gcloud logging read 'resource.type="http_load_balancer" AND httpRequest.status=429' \
            --limit 50 \
            --format="table(timestamp, httpRequest.requestMethod, httpRequest.requestUrl, httpRequest.status, httpRequest.remoteIp)"
        ;;
    4)
        echo -e "${BLUE}Fetching requests by country...${NC}"
        gcloud logging read 'resource.type="http_load_balancer"' \
            --limit 100 \
            --format="table(timestamp, httpRequest.remoteIp, httpRequest.status, jsonPayload.country)"
        ;;
    5)
        echo -e "${BLUE}Fetching detailed request logs...${NC}"
        gcloud logging read 'resource.type="http_load_balancer"' \
            --limit 100 \
            --format json | jq '.[] | {timestamp: .timestamp, method: .httpRequest.requestMethod, url: .httpRequest.requestUrl, status: .httpRequest.status, ip: .httpRequest.remoteIp, userAgent: .httpRequest.userAgent}'
        ;;
    *)
        echo "Invalid choice"
        exit 1
        ;;
esac

echo ""
echo -e "${YELLOW}To stream logs in real-time:${NC}"
echo "gcloud logging tail 'resource.type=\"http_load_balancer\"'"
echo ""
echo -e "${YELLOW}To export logs to BigQuery for analysis:${NC}"
echo "gcloud logging sinks create waf-logs-sink bigquery.googleapis.com/projects/$PROJECT_ID/datasets/waf_logs --log-filter='resource.type=\"http_load_balancer\"'"
echo ""
