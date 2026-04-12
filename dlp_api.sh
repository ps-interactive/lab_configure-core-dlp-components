#!/bin/bash
# DLP API Helper Script for CarvedRock DLP Lab
# This script loads the DLP engine and initializes the environment

DLP_LAB_DIR="/home/ubuntu/dlp_lab"
DLP_STATE_DIR="$DLP_LAB_DIR/.state"

# Initialize state files if they don't exist
if [ ! -f "$DLP_STATE_DIR/connectors.json" ]; then
    echo "[]" > "$DLP_STATE_DIR/connectors.json"
fi
if [ ! -f "$DLP_STATE_DIR/classifiers.json" ]; then
    echo '{"enabled":[],"custom":[]}' > "$DLP_STATE_DIR/classifiers.json"
fi
if [ ! -f "$DLP_STATE_DIR/policies.json" ]; then
    echo "[]" > "$DLP_STATE_DIR/policies.json"
fi
if [ ! -f "$DLP_STATE_DIR/events.json" ]; then
    echo "[]" > "$DLP_STATE_DIR/events.json"
fi

# Source the DLP engine
source "$DLP_LAB_DIR/dlp_engine.sh"

echo "DLP API helper loaded successfully."
echo "System Status: OPERATIONAL"
echo "Available commands: dlp_connector, dlp_classifier, dlp_policy, dlp_scan, dlp_report"
