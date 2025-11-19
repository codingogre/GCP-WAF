#!/bin/bash

# Add Pub/Sub scope to elastic-agent VM
# This requires stopping and restarting the VM

set -e

# Configuration
PROJECT_ID="primal-carport-153214"
VM_NAME="elastic-agent"
ZONE="us-central1-a"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Add Pub/Sub Scope to elastic-agent VM${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""
echo -e "${YELLOW}WARNING: This will stop and restart the VM${NC}"
echo ""

# Set project
gcloud config set project $PROJECT_ID

# Check current scopes
echo -e "${YELLOW}Current scopes on $VM_NAME:${NC}"
gcloud compute instances describe $VM_NAME --zone=$ZONE --format="list(serviceAccounts[0].scopes)"
echo ""

# Confirm
read -p "Stop the VM and add Pub/Sub scope? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    echo "Operation cancelled."
    exit 0
fi

# Stop the VM
echo ""
echo -e "${YELLOW}Stopping $VM_NAME...${NC}"
gcloud compute instances stop $VM_NAME --zone=$ZONE

# Update scopes to include Pub/Sub
echo -e "${YELLOW}Adding Pub/Sub scope...${NC}"
gcloud compute instances set-service-account $VM_NAME \
    --zone=$ZONE \
    --scopes=https://www.googleapis.com/auth/devstorage.read_only,https://www.googleapis.com/auth/logging.write,https://www.googleapis.com/auth/monitoring.write,https://www.googleapis.com/auth/service.management.readonly,https://www.googleapis.com/auth/servicecontrol,https://www.googleapis.com/auth/trace.append,https://www.googleapis.com/auth/pubsub

# Start the VM
echo -e "${YELLOW}Starting $VM_NAME...${NC}"
gcloud compute instances start $VM_NAME --zone=$ZONE

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}Pub/Sub Scope Added Successfully!${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

# Verify new scopes
echo -e "${YELLOW}New scopes on $VM_NAME:${NC}"
gcloud compute instances describe $VM_NAME --zone=$ZONE --format="list(serviceAccounts[0].scopes)"
echo ""

echo -e "${GREEN}✓ VM has been restarted with Pub/Sub scope${NC}"
echo -e "${GREEN}✓ Elastic Agent can now access Pub/Sub${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Wait for VM to fully boot (~30 seconds)"
echo "2. Restart Elastic Agent service if needed"
echo "3. Elastic Agent should now be able to pull messages from Pub/Sub"
echo ""
