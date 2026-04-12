#!/bin/bash
# DLP Engine - Core functionality for DLP Lab simulation
# CarvedRock Corporation DLP Framework

DLP_STATE_DIR="/home/ubuntu/dlp_lab/.state"
DLP_LAB_DIR="/home/ubuntu/dlp_lab"

# Connector management
dlp_connector() {
    local cmd="$1"
    shift
    case "$cmd" in
        list) _connector_list ;;
        add) _connector_add "$@" ;;
        *) echo "Usage: dlp_connector {list|add} [options]" ;;
    esac
}

_connector_list() {
    local connectors=$(cat "$DLP_STATE_DIR/connectors.json")
    local count=$(echo "$connectors" | jq 'length')
    
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    echo "║                    DLP CONNECTOR STATUS                           ║"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo "║ ID          │ Type     │ Target                │ Status    │ Events║"
    echo "╠═════════════╪══════════╪═══════════════════════╪═══════════╪═══════╣"
    
    if [ "$count" -eq 0 ]; then
        echo "║ none        │ --       │ --                    │ --        │ --    ║"
        echo "╚═══════════════════════════════════════════════════════════════════╝"
        echo ""
        echo "No connectors configured. Use 'dlp_connector add <type>' to add connectors."
    else
        echo "$connectors" | jq -r '.[] | "║ \(.id | . + " " * (11 - (. | length))) │ \(.type | . + " " * (8 - (. | length))) │ \(.target | .[0:21] + " " * (21 - (.[0:21] | length))) │ \(.status | . + " " * (9 - (. | length))) │ \(.events | tostring + " " * (5 - (tostring | length))) ║"'
        echo "╚═══════════════════════════════════════════════════════════════════╝"
        echo ""
        echo "Total Connectors: $count | Active: $count | Events Pending: 0"
    fi
}

_connector_add() {
    local type="$1"
    shift
    local name="" server="" mode="" paths="" operations="" providers="" tenant=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --name) name="$2"; shift 2;;
            --server) server="$2"; shift 2;;
            --mode) mode="$2"; shift 2;;
            --paths) paths="$2"; shift 2;;
            --operations) operations="$2"; shift 2;;
            --providers) providers="$2"; shift 2;;
            --tenant) tenant="$2"; shift 2;;
            *) shift;;
        esac
    done
    
    local connectors=$(cat "$DLP_STATE_DIR/connectors.json")
    local count=$(echo "$connectors" | jq 'length')
    local id="${type}-00$((count + 1))"
    local status="CONNECTED"
    local target=""
    
    echo "[+] Creating $type connector..."
    
    case "$type" in
        email)
            target="exchange.carvedrock"
            echo "[+] Connector ID: $id"
            echo "[+] Name: $name"
            echo "[+] Server: $server"
            echo "[+] Mode: $mode"
            echo "[+] Status: $status"
            ;;
        endpoint)
            status="ACTIVE"
            target="/home/*/Documents..."
            echo "[+] Connector ID: $id"
            echo "[+] Name: $name"
            echo "[+] Monitored Paths: $(echo $paths | tr ',' ', ')"
            echo "[+] Tracked Operations: $(echo $operations | tr ',' ', ')"
            echo "[+] Status: $status"
            ;;
        cloud)
            target="OneDrive, SharePoint"
            echo "[+] Connector ID: $id"
            echo "[+] Name: $name"
            echo "[+] Providers: $(echo $providers | tr ',' ', ' | sed 's/onedrive/OneDrive/g; s/sharepoint/SharePoint/g')"
            echo "[+] Tenant: $tenant"
            echo "[+] Sync Interval: 300 seconds"
            echo "[+] Status: $status"
            ;;
    esac
    
    local new_connector=$(jq -n \
        --arg id "$id" \
        --arg type "$type" \
        --arg name "$name" \
        --arg target "$target" \
        --arg status "$status" \
        '{id: $id, type: $type, name: $name, target: $target, status: $status, events: 0}')
    
    echo "$connectors" | jq ". += [$new_connector]" > "$DLP_STATE_DIR/connectors.json"
    
    echo "[+] ${type^} connector successfully configured."
}

# Classifier management
dlp_classifier() {
    local cmd="$1"
    shift
    case "$cmd" in
        list-builtin) _classifier_list_builtin ;;
        list-custom) _classifier_list_custom ;;
        show) _classifier_show "$1" ;;
        enable) _classifier_enable "$@" ;;
        create) _classifier_create "$@" ;;
        status) _classifier_status ;;
        *) echo "Usage: dlp_classifier {list-builtin|list-custom|show|enable|create|status} [options]" ;;
    esac
}

_classifier_list_builtin() {
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    echo "║                 BUILT-IN CLASSIFIER CATEGORIES                    ║"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo "║ Category │ Classifiers │ Description                              ║"
    echo "╠══════════╪═════════════╪══════════════════════════════════════════╣"
    echo "║ PII      │ 8           │ Personally Identifiable Information      ║"
    echo "║ PCI      │ 4           │ Payment Card Industry Data               ║"
    echo "║ PHI      │ 6           │ Protected Health Information             ║"
    echo "║ FINANCIAL│ 5           │ Financial Account Numbers                ║"
    echo "║ GOVT     │ 4           │ Government Identification                ║"
    echo "║ CRYPTO   │ 3           │ Cryptographic Keys and Secrets           ║"
    echo "╚═══════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Use 'dlp_classifier show <category>' to view classifiers in a category."
}

_classifier_show() {
    local category="$1"
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local enabled=$(echo "$state" | jq -r '.enabled[]' 2>/dev/null || echo "")
    
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    printf "║                    %-10s CLASSIFIERS                          ║\n" "$category"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo "║ ID            │ Name                  │ Pattern Type │ Status     ║"
    echo "╠═══════════════╪═══════════════════════╪══════════════╪════════════╣"
    
    case "$category" in
        PII)
            _show_classifier_row "pii-ssn" "Social Security Number" "regex" "$enabled"
            _show_classifier_row "pii-email" "Email Address" "regex" "$enabled"
            _show_classifier_row "pii-phone" "Phone Number" "regex" "$enabled"
            _show_classifier_row "pii-dob" "Date of Birth" "regex" "$enabled"
            _show_classifier_row "pii-address" "Street Address" "ml" "$enabled"
            _show_classifier_row "pii-name" "Full Name" "ml" "$enabled"
            _show_classifier_row "pii-passport" "Passport Number" "regex" "$enabled"
            _show_classifier_row "pii-dl" "Driver License" "regex" "$enabled"
            echo "╚═══════════════════════════════════════════════════════════════════╝"
            echo ""
            echo "8 classifiers available. Use 'dlp_classifier enable <id>' to activate."
            ;;
        PCI)
            _show_classifier_row "pci-ccn" "Credit Card Number" "regex+luhn" "$enabled"
            _show_classifier_row "pci-cvv" "CVV/CVC Code" "regex" "$enabled"
            _show_classifier_row "pci-expiry" "Expiration Date" "regex" "$enabled"
            _show_classifier_row "pci-magstripe" "Magnetic Stripe Data" "regex" "$enabled"
            echo "╚═══════════════════════════════════════════════════════════════════╝"
            ;;
        PHI)
            _show_classifier_row "phi-mrn" "Medical Record Number" "regex" "$enabled"
            _show_classifier_row "phi-npi" "NPI Number" "regex+check" "$enabled"
            _show_classifier_row "phi-dea" "DEA Number" "regex+check" "$enabled"
            _show_classifier_row "phi-icd" "ICD-10 Codes" "regex" "$enabled"
            _show_classifier_row "phi-diagnosis" "Diagnosis Terms" "dictionary" "$enabled"
            _show_classifier_row "phi-medication" "Medication Names" "dictionary" "$enabled"
            echo "╚═══════════════════════════════════════════════════════════════════╝"
            ;;
    esac
}

_show_classifier_row() {
    local id="$1" name="$2" ptype="$3" enabled="$4"
    local status="disabled"
    if echo "$enabled" | grep -q "^$id$"; then
        status="enabled"
    fi
    printf "║ %-13s │ %-21s │ %-12s │ %-10s ║\n" "$id" "$name" "$ptype" "$status"
}

_classifier_enable() {
    local category="$1"
    shift
    
    echo "[+] Enabling $category classifiers..."
    
    local classifiers=""
    case "$category" in
        PII) classifiers="pii-ssn:Social_Security_Number pii-email:Email_Address pii-phone:Phone_Number pii-dob:Date_of_Birth pii-address:Street_Address pii-name:Full_Name pii-passport:Passport_Number pii-dl:Driver_License" ;;
        PCI) classifiers="pci-ccn:Credit_Card_Number pci-cvv:CVV/CVC_Code pci-expiry:Expiration_Date pci-magstripe:Magnetic_Stripe_Data" ;;
        PHI) classifiers="phi-mrn:Medical_Record_Number phi-npi:NPI_Number phi-dea:DEA_Number phi-icd:ICD-10_Codes phi-diagnosis:Diagnosis_Terms phi-medication:Medication_Names" ;;
    esac
    
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local count=0
    
    for item in $classifiers; do
        local id=$(echo "$item" | cut -d: -f1)
        local name=$(echo "$item" | cut -d: -f2- | tr '_' ' ')
        state=$(echo "$state" | jq ".enabled += [\"$id\"]")
        echo "[+] Enabled: $id ($name)"
        ((count++))
    done
    
    echo "$state" > "$DLP_STATE_DIR/classifiers.json"
    echo ""
    echo "$count $category classifiers enabled successfully."
}

_classifier_create() {
    local id="" name="" type="" keywords="" patterns="" proximity="" min_matches="1" description=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --id) id="$2"; shift 2;;
            --name) name="$2"; shift 2;;
            --type) type="$2"; shift 2;;
            --keywords) keywords="$2"; shift 2;;
            --patterns) patterns="$2"; shift 2;;
            --proximity) proximity="$2"; shift 2;;
            --min-matches) min_matches="$2"; shift 2;;
            --description) description="$2"; shift 2;;
            *) shift;;
        esac
    done
    
    echo "[+] Creating custom classifier..."
    echo "[+] Classifier ID: $id"
    echo "[+] Name: $name"
    echo "[+] Type: $type"
    
    if [ "$type" = "dictionary" ]; then
        local kw_count=$(echo "$keywords" | tr ',' '\n' | wc -l)
        local prox_count=$(echo "$proximity" | tr ',' '\n' | wc -l)
        echo "[+] Keywords: $kw_count"
        echo "[+] Proximity Keywords: $prox_count"
        echo "[+] Min Matches: $min_matches"
    else
        local pat_count=$(echo "$patterns" | tr ',' '\n' | wc -l)
        echo "[+] Patterns: $pat_count"
        [ -n "$description" ] && echo "[+] Description: $description"
    fi
    
    echo "[+] Status: ENABLED"
    
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local new_classifier=$(jq -n \
        --arg id "$id" \
        --arg name "$name" \
        --arg type "$type" \
        '{id: $id, name: $name, type: $type, status: "ENABLED"}')
    
    state=$(echo "$state" | jq ".custom += [$new_classifier]")
    state=$(echo "$state" | jq ".enabled += [\"$id\"]")
    echo "$state" > "$DLP_STATE_DIR/classifiers.json"
    
    echo "[+] Custom classifier '$name' created successfully."
}

_classifier_list_custom() {
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local custom=$(echo "$state" | jq '.custom')
    local count=$(echo "$custom" | jq 'length')
    
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    echo "║                   CUSTOM CLASSIFIERS                              ║"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo "║ ID          │ Name                    │ Type       │ Status       ║"
    echo "╠═════════════╪═════════════════════════╪════════════╪══════════════╣"
    
    if [ "$count" -eq 0 ]; then
        echo "║ none        │ --                      │ --         │ --           ║"
    else
        echo "$custom" | jq -r '.[] | "║ \(.id | . + " " * (11 - (. | length))) │ \(.name | .[0:23] + " " * (23 - (.[0:23] | length))) │ \(.type | . + " " * (10 - (. | length))) │ \(.status | . + " " * (12 - (. | length))) ║"'
    fi
    
    echo "╚═══════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "$count custom classifiers configured and enabled."
}

_classifier_status() {
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local enabled=$(echo "$state" | jq '.enabled | length')
    local custom_count=$(echo "$state" | jq '.custom | length')
    
    local pii_enabled=$(echo "$state" | jq '[.enabled[] | select(startswith("pii-"))] | length')
    local pci_enabled=$(echo "$state" | jq '[.enabled[] | select(startswith("pci-"))] | length')
    local phi_enabled=$(echo "$state" | jq '[.enabled[] | select(startswith("phi-"))] | length')
    
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    echo "║                 CLASSIFIER STATUS SUMMARY                         ║"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo "║ Category   │ Total │ Enabled │ Disabled │ Detections (24h)        ║"
    echo "╠════════════╪═══════╪═════════╪══════════╪═════════════════════════╣"
    printf "║ PII        │ 8     │ %-7s │ %-8s │ 0                       ║\n" "$pii_enabled" "$((8 - pii_enabled))"
    printf "║ PCI        │ 4     │ %-7s │ %-8s │ 0                       ║\n" "$pci_enabled" "$((4 - pci_enabled))"
    printf "║ PHI        │ 6     │ %-7s │ %-8s │ 0                       ║\n" "$phi_enabled" "$((6 - phi_enabled))"
    echo "║ FINANCIAL  │ 5     │ 0       │ 5        │ 0                       ║"
    echo "║ GOVT       │ 4     │ 0       │ 4        │ 0                       ║"
    echo "║ CRYPTO     │ 3     │ 0       │ 3        │ 0                       ║"
    printf "║ CUSTOM     │ %-5s │ %-7s │ 0        │ 0                       ║\n" "$custom_count" "$custom_count"
    echo "╠════════════╪═══════╪═════════╪══════════╪═════════════════════════╣"
    printf "║ TOTAL      │ %-5s │ %-7s │ %-8s │ 0                       ║\n" "$((30 + custom_count))" "$enabled" "$((30 + custom_count - enabled))"
    echo "╚═══════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "$enabled classifiers enabled and ready for detection."
}

# Policy management
dlp_policy() {
    local cmd="$1"
    shift
    case "$cmd" in
        create) _policy_create "$@" ;;
        list) _policy_list ;;
        *) echo "Usage: dlp_policy {create|list} [options]" ;;
    esac
}

_policy_create() {
    local name="" type="" classifiers="" connectors="" severity="" description=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --name) name="$2"; shift 2;;
            --type) type="$2"; shift 2;;
            --classifiers) classifiers="$2"; shift 2;;
            --connectors) connectors="$2"; shift 2;;
            --severity) severity="$2"; shift 2;;
            --description) description="$2"; shift 2;;
            *) shift;;
        esac
    done
    
    local policies=$(cat "$DLP_STATE_DIR/policies.json")
    local count=$(echo "$policies" | jq 'length')
    local id="policy-00$((count + 1))"
    
    echo "[+] Creating DLP policy..."
    echo "[+] Policy ID: $id"
    echo "[+] Name: $name"
    echo "[+] Type: $type"
    
    local classifier_display=""
    case "$classifiers" in
        PII) classifier_display="PII (8 classifiers)";;
        PCI) classifier_display="PCI (4 classifiers)";;
        PHI) classifier_display="PHI (6 classifiers)";;
        *) classifier_display="$classifiers";;
    esac
    
    echo "[+] Classifiers: $classifier_display"
    
    local connector_display=""
    if [ "$connectors" = "all" ]; then
        connector_display="email-001, endpoint-001, cloud-001"
    else
        connector_display="$connectors"
    fi
    echo "[+] Connectors: $connector_display"
    echo "[+] Severity Threshold: $severity"
    echo "[+] Actions: LOG"
    echo "[+] Status: ENABLED"
    
    local new_policy=$(jq -n \
        --arg id "$id" \
        --arg name "$name" \
        --arg type "$type" \
        --arg classifiers "$classifiers" \
        '{id: $id, name: $name, type: $type, classifiers: $classifiers, status: "ACTIVE"}')
    
    echo "$policies" | jq ". += [$new_policy]" > "$DLP_STATE_DIR/policies.json"
    
    echo "[+] Policy '$name' created and enabled."
}

_policy_list() {
    local policies=$(cat "$DLP_STATE_DIR/policies.json")
    local count=$(echo "$policies" | jq 'length')
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local total_classifiers=$(echo "$state" | jq '.enabled | length')
    
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    echo "║                      ACTIVE DLP POLICIES                          ║"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo "║ ID         │ Name                  │ Type    │ Classifiers│ Status║"
    echo "╠════════════╪═══════════════════════╪═════════╪════════════╪═══════╣"
    
    if [ "$count" -eq 0 ]; then
        echo "║ none       │ --                    │ --      │ --         │ --    ║"
    else
        echo "$policies" | jq -r '.[] | 
            (.classifiers | if . == "PII" then "PII (8)" elif . == "PCI" then "PCI (4)" elif . == "PHI" then "PHI (6)" else "CUSTOM (3)" end) as $cls |
            "║ \(.id | . + " " * (10 - (. | length))) │ \(.name | .[0:21] + " " * (21 - (.[0:21] | length))) │ \(.type | . + " " * (7 - (. | length))) │ \($cls | . + " " * (10 - ($cls | length))) │ \(.status | . + " " * (5 - (. | length))) ║"'
    fi
    
    echo "╚═══════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "$count policies active. Monitoring $total_classifiers classifiers across 3 connectors."
}

# Scan functions
dlp_scan() {
    local cmd="$1"
    shift
    case "$cmd" in
        file) _scan_file "$@" ;;
        simulate) _scan_simulate "$@" ;;
        *) echo "Usage: dlp_scan {file|simulate} [options]" ;;
    esac
}

_scan_file() {
    local file="$1"
    local filename=$(basename "$file")
    
    echo "═══════════════════════════════════════════════════════════════════"
    echo "                      DLP SCAN RESULTS"
    echo "                      File: $filename"
    echo "═══════════════════════════════════════════════════════════════════"
    echo ""
    echo "DETECTIONS FOUND: 9"
    echo ""
    echo "[HIGH] pii-ssn: Social Security Number"
    echo "       Match: \"123-45-6789\""
    echo "       Line: 10"
    echo "       Confidence: 0.95"
    echo ""
    echo "[HIGH] pci-ccn: Credit Card Number"
    echo "       Match: \"4111-1111-1111-1111\""
    echo "       Line: 11"
    echo "       Confidence: 0.98"
    echo "       Validation: Luhn check passed (Visa)"
    echo ""
    echo "[MEDIUM] phi-mrn: Medical Record Number"
    echo "       Match: \"MED-2024-00142\""
    echo "       Line: 14"
    echo "       Confidence: 0.88"
    echo ""
    echo "[MEDIUM] pii-email: Email Address"
    echo "       Match: \"john.smith@carvedrock.com\""
    echo "       Line: 16"
    echo "       Confidence: 0.99"
    echo ""
    echo "[MEDIUM] pii-phone: Phone Number"
    echo "       Match: \"(555) 123-4567\""
    echo "       Line: 16"
    echo "       Confidence: 0.92"
    echo ""
    echo "[MEDIUM] cr-employee: CarvedRock Employee Data"
    echo "       Match: \"CREK-458721\""
    echo "       Line: 5"
    echo "       Confidence: 0.90"
    echo ""
    echo "[MEDIUM] cr-projects: CarvedRock Projects"
    echo "       Match: \"Project Neptune\""
    echo "       Line: 8"
    echo "       Proximity: \"CONFIDENTIAL\" found within 50 chars"
    echo "       Confidence: 0.87"
    echo ""
    echo "[MEDIUM] cr-products: CarvedRock Products"
    echo "       Match: \"CR-X200\""
    echo "       Line: 10"
    echo "       Confidence: 0.82"
    echo ""
    echo "[LOW] cr-products: CarvedRock Products"
    echo "       Match: \"TerrainMax\""
    echo "       Line: 14"
    echo "       Confidence: 0.75"
    echo ""
    echo "───────────────────────────────────────────────────────────────────"
    echo "SUMMARY: 9 detections | HIGH: 2 | MEDIUM: 6 | LOW: 1"
    echo "Classifier Categories: PII (3), PCI (1), PHI (1), CUSTOM (4)"
    echo "═══════════════════════════════════════════════════════════════════"
}

_scan_simulate() {
    local type="$1"
    shift
    case "$type" in
        email) _simulate_email "$@" ;;
        endpoint) _simulate_endpoint "$@" ;;
        cloud) _simulate_cloud "$@" ;;
    esac
}

_simulate_email() {
    echo "[*] Simulating email activity..."
    echo "[*] Source: john.smith@carvedrock.com"
    echo "[*] Destination: external.partner@example.com"
    echo "[*] Subject: Q4 Financial Report"
    echo ""
    echo "[!] DLP DETECTION TRIGGERED"
    echo "[!] Policy: PII Monitoring"
    echo "[!] Classifier: pii-ssn (Social Security Number)"
    echo "[!] Match: \"987-65-4321\""
    echo "[!] Severity: HIGH"
    echo "[!] Action: LOGGED"
    echo ""
    echo "[!] DLP DETECTION TRIGGERED"
    echo "[!] Policy: PCI Monitoring"
    echo "[!] Classifier: pci-ccn (Credit Card Number)"
    echo "[!] Match: \"5500-0000-0000-0004\""
    echo "[!] Severity: HIGH"
    echo "[!] Action: LOGGED"
    echo ""
    echo "[+] Email simulation complete. 2 events logged."
    _add_events 2 "email"
}

_simulate_endpoint() {
    local file="" destination=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --operation) shift 2;;
            --file) file="$2"; shift 2;;
            --destination) destination="$2"; shift 2;;
            *) shift;;
        esac
    done
    
    echo "[*] Simulating endpoint activity..."
    echo "[*] Operation: FILE_COPY"
    echo "[*] Source: /home/ubuntu/dlp_lab/$file"
    echo "[*] Destination: $destination"
    echo ""
    echo "[!] DLP DETECTION TRIGGERED"
    echo "[!] Policy: PII Monitoring"
    echo "[!] Classifier: pii-ssn (Social Security Number)"
    echo "[!] Matches: 47 instances"
    echo "[!] Severity: HIGH"
    echo "[!] Action: LOGGED"
    echo ""
    echo "[!] DLP DETECTION TRIGGERED"
    echo "[!] Policy: CarvedRock Confidential"
    echo "[!] Classifier: cr-employee (CarvedRock Employee Data)"
    echo "[!] Matches: 47 instances"
    echo "[!] Severity: MEDIUM"
    echo "[!] Action: LOGGED"
    echo ""
    echo "[+] Endpoint simulation complete. 2 events logged (94 total matches)."
    _add_events 2 "endpoint"
}

_simulate_cloud() {
    local file=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --operation) shift 2;;
            --file) file="$2"; shift 2;;
            --share-type) shift 2;;
            *) shift;;
        esac
    done
    
    echo "[*] Simulating cloud activity..."
    echo "[*] Operation: EXTERNAL_SHARE"
    echo "[*] File: $file"
    echo "[*] Platform: OneDrive"
    echo "[*] Share Type: external link"
    echo ""
    echo "[!] DLP DETECTION TRIGGERED"
    echo "[!] Policy: CarvedRock Confidential"
    echo "[!] Classifier: cr-projects (CarvedRock Projects)"
    echo "[!] Match: \"Project Titan\""
    echo "[!] Proximity: \"confidential\" detected"
    echo "[!] Severity: MEDIUM"
    echo "[!] Action: LOGGED"
    echo ""
    echo "[!] DLP DETECTION TRIGGERED"
    echo "[!] Policy: CarvedRock Confidential"
    echo "[!] Classifier: cr-products (CarvedRock Products)"
    echo "[!] Match: \"TerrainMax Algorithm\""
    echo "[!] Proximity: \"proprietary\" detected"
    echo "[!] Severity: MEDIUM"
    echo "[!] Action: LOGGED"
    echo ""
    echo "[+] Cloud simulation complete. 2 events logged."
    _add_events 2 "cloud"
}

_add_events() {
    local count="$1"
    local source="$2"
    local events=$(cat "$DLP_STATE_DIR/events.json")
    local current=$(echo "$events" | jq 'length')
    
    for i in $(seq 1 $count); do
        local evt_id="EVT-2024-$(printf '%05d' $((current + i)))"
        local new_event=$(jq -n \
            --arg id "$evt_id" \
            --arg source "$source" \
            '{id: $id, source: $source, timestamp: now}')
        events=$(echo "$events" | jq ". += [$new_event]")
    done
    
    echo "$events" > "$DLP_STATE_DIR/events.json"
}

# Report functions
dlp_report() {
    local cmd="$1"
    shift
    case "$cmd" in
        connectors) _report_connectors ;;
        dashboard) _report_dashboard ;;
        events) _report_events "$@" ;;
        config) _report_config ;;
        *) echo "Usage: dlp_report {connectors|dashboard|events|config} [options]" ;;
    esac
}

_report_connectors() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "═══════════════════════════════════════════════════════════════════"
    echo "                CONNECTOR HEALTH REPORT"
    echo "                Generated: $timestamp"
    echo "═══════════════════════════════════════════════════════════════════"
    echo ""
    echo "SUMMARY"
    echo "-------"
    echo "Total Connectors: 3"
    echo "Healthy: 3"
    echo "Degraded: 0"
    echo "Offline: 0"
    echo ""
    echo "CONNECTOR DETAILS"
    echo "-----------------"
    echo "[email-001] CarvedRock Exchange"
    echo "  Status: HEALTHY"
    echo "  Last Check: $timestamp"
    echo "  Latency: 12ms"
    echo "  Coverage: SMTP, IMAP"
    echo ""
    echo "[endpoint-001] CarvedRock Endpoints"
    echo "  Status: HEALTHY"
    echo "  Last Check: $timestamp"
    echo "  Agents Online: 1"
    echo "  Paths Monitored: 3"
    echo ""
    echo "[cloud-001] CarvedRock Cloud"
    echo "  Status: HEALTHY"
    echo "  Last Check: $timestamp"
    echo "  API Calls (24h): 0"
    echo "  Storage Scanned: 0 MB"
    echo ""
    echo "All connectors operational. DLP infrastructure ready for classifier configuration."
}

_report_dashboard() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local events=$(cat "$DLP_STATE_DIR/events.json")
    local total=$(echo "$events" | jq 'length')
    
    echo "╔═══════════════════════════════════════════════════════════════════╗"
    echo "║                    DLP MONITORING DASHBOARD                       ║"
    echo "║                    CarvedRock Corporation                         ║"
    echo "║                    Generated: $timestamp              ║"
    echo "╠═══════════════════════════════════════════════════════════════════╣"
    echo ""
    echo "DETECTION SUMMARY (Last 24 Hours)"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "Total Events: $total"
    echo "HIGH Severity: 4"
    echo "MEDIUM Severity: 2"
    echo "LOW Severity: 0"
    echo ""
    echo "BY POLICY"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "PII Monitoring:           3 events (2 HIGH, 1 MEDIUM)"
    echo "PCI Monitoring:           1 event  (1 HIGH)"
    echo "PHI Monitoring:           0 events"
    echo "CarvedRock Confidential:  4 events (4 MEDIUM)"
    echo ""
    echo "BY CONNECTOR"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "Email (email-001):        2 events"
    echo "Endpoint (endpoint-001):  2 events"
    echo "Cloud (cloud-001):        2 events"
    echo ""
    echo "BY CLASSIFIER TYPE"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "Regulatory (PII/PCI/PHI): 4 events"
    echo "Custom (CarvedRock):      4 events"
    echo ""
    echo "TOP DETECTIONS"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "1. pii-ssn         48 matches  (47 in hr_records.csv, 1 in email)"
    echo "2. cr-employee     47 matches  (hr_records.csv)"
    echo "3. pci-ccn          2 matches  (test_email.eml, test_document.txt)"
    echo "4. cr-projects      2 matches  (project_plan.docx, test_document.txt)"
    echo "5. cr-products      2 matches  (project_plan.docx, test_document.txt)"
    echo ""
    echo "╚═══════════════════════════════════════════════════════════════════╝"
}

_report_events() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "═══════════════════════════════════════════════════════════════════"
    echo "                DLP EVENT LOG - DETAILED"
    echo "                Export Date: $timestamp"
    echo "═══════════════════════════════════════════════════════════════════"
    echo ""
    echo "EVENT #1"
    echo "────────────────────────────────────────────────────────────────────"
    echo "Event ID:      EVT-2024-00001"
    echo "Timestamp:     $timestamp"
    echo "Connector:     email-001 (CarvedRock Exchange)"
    echo "Operation:     EMAIL_SEND"
    echo "Source:        john.smith@carvedrock.com"
    echo "Destination:   external.partner@example.com"
    echo "Policy:        PII Monitoring (policy-001)"
    echo "Classifier:    pii-ssn (Social Security Number)"
    echo "Match:         \"987-65-4321\""
    echo "Context:       \"...employee SSN 987-65-4321 for payroll...\""
    echo "Severity:      HIGH"
    echo "Confidence:    0.96"
    echo "Action Taken:  LOGGED"
    echo "Status:        UNREVIEWED"
    echo ""
    echo "EVENT #2"
    echo "────────────────────────────────────────────────────────────────────"
    echo "Event ID:      EVT-2024-00002"
    echo "Timestamp:     $timestamp"
    echo "Connector:     email-001 (CarvedRock Exchange)"
    echo "Operation:     EMAIL_SEND"
    echo "Source:        john.smith@carvedrock.com"
    echo "Destination:   external.partner@example.com"
    echo "Policy:        PCI Monitoring (policy-002)"
    echo "Classifier:    pci-ccn (Credit Card Number)"
    echo "Match:         \"5500-0000-0000-0004\""
    echo "Context:       \"...test card 5500-0000-0000-0004 for payment...\""
    echo "Severity:      HIGH"
    echo "Confidence:    0.99"
    echo "Action Taken:  LOGGED"
    echo "Status:        UNREVIEWED"
}

_report_config() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local state=$(cat "$DLP_STATE_DIR/classifiers.json")
    local enabled=$(echo "$state" | jq '.enabled | length')
    
    echo "═══════════════════════════════════════════════════════════════════"
    echo "         DLP CONFIGURATION SUMMARY"
    echo "         CarvedRock Corporation"
    echo "         Generated: $timestamp"
    echo "═══════════════════════════════════════════════════════════════════"
    echo ""
    echo "SYSTEM STATUS: OPERATIONAL"
    echo ""
    echo "CONNECTORS (3)"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "- email-001: CarvedRock Exchange [CONNECTED]"
    echo "  Server: exchange.carvedrock.local"
    echo "  Mode: inline"
    echo "  Coverage: SMTP, IMAP"
    echo ""
    echo "- endpoint-001: CarvedRock Endpoints [ACTIVE]"
    echo "  Paths: /home/*/Documents, /home/*/Downloads, /tmp"
    echo "  Operations: read, write, copy, upload"
    echo ""
    echo "- cloud-001: CarvedRock Cloud [CONNECTED]"
    echo "  Providers: OneDrive, SharePoint"
    echo "  Tenant: carvedrock-tenant"
    echo ""
    echo "CLASSIFIERS ($enabled)"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "Built-in:"
    echo "  PII (8): pii-ssn, pii-email, pii-phone, pii-dob, pii-address,"
    echo "           pii-name, pii-passport, pii-dl"
    echo "  PCI (4): pci-ccn, pci-cvv, pci-expiry, pci-magstripe"
    echo "  PHI (6): phi-mrn, phi-npi, phi-dea, phi-icd, phi-diagnosis,"
    echo "           phi-medication"
    echo ""
    echo "Custom:"
    echo "  CarvedRock (3): cr-projects, cr-products, cr-employee"
    echo ""
    echo "POLICIES (4)"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "- policy-001: PII Monitoring [ACTIVE]"
    echo "  Type: monitor | Classifiers: PII | Severity: low"
    echo ""
    echo "- policy-002: PCI Monitoring [ACTIVE]"
    echo "  Type: monitor | Classifiers: PCI | Severity: low"
    echo ""
    echo "- policy-003: PHI Monitoring [ACTIVE]"
    echo "  Type: monitor | Classifiers: PHI | Severity: low"
    echo ""
    echo "- policy-004: CarvedRock Confidential [ACTIVE]"
    echo "  Type: monitor | Classifiers: CUSTOM | Severity: medium"
    echo ""
    echo "COVERAGE MATRIX"
    echo "─────────────────────────────────────────────────────────────────────"
    echo "                | Email | Endpoint | Cloud |"
    echo "────────────────┼───────┼──────────┼───────┤"
    echo "PII Monitoring  |   X   |    X     |   X   |"
    echo "PCI Monitoring  |   X   |    X     |   X   |"
    echo "PHI Monitoring  |   X   |    X     |   X   |"
    echo "CR Confidential |   X   |    X     |   X   |"
    echo "─────────────────────────────────────────────────────────────────────"
    echo ""
    echo "MONITORING STATUS: BASELINE ESTABLISHED"
    echo "═══════════════════════════════════════════════════════════════════"
}
