#!/bin/bash
# ============================================
# Jenkins Execute Shell: Manage Security Groups
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

ACTION="${ACTION:-list}"            # list, add-rule, remove-rule
SG_ID="${SG_ID:-}"                  # Security group ID
PORT="${PORT:-8080}"
PROTOCOL="${PROTOCOL:-tcp}"
CIDR="${CIDR:-0.0.0.0/0}"
DESCRIPTION="${DESCRIPTION:-Jenkins managed rule}"

echo "============================================"
echo "  Security Group Manager"
echo "============================================"

case "$ACTION" in
    list)
        echo "Listing all security groups:"
        aws ec2 describe-security-groups \
            --query 'SecurityGroups[*].[GroupId,GroupName,VpcId,IpPermissions[*].IpRanges]' \
            --output table

        if [ -n "$SG_ID" ]; then
            echo ""
            echo "Details for ${SG_ID}:"
            aws ec2 describe-security-groups \
                --group-ids "$SG_ID" \
                --output json | python3 -m json.tool 2>/dev/null || \
            aws ec2 describe-security-groups \
                --group-ids "$SG_ID" \
                --output json
        fi
        ;;

    add-rule)
        if [ -z "$SG_ID" ]; then
            echo "ERROR: SG_ID is required"
            exit 1
        fi
        echo "Adding inbound rule to ${SG_ID}:"
        echo "  Port: ${PORT}, Protocol: ${PROTOCOL}, CIDR: ${CIDR}"
        aws ec2 authorize-security-group-ingress \
            --group-id "$SG_ID" \
            --protocol "$PROTOCOL" \
            --port "$PORT" \
            --cidr "$CIDR" \
            --output table
        echo "Rule added successfully!"
        ;;

    remove-rule)
        if [ -z "$SG_ID" ]; then
            echo "ERROR: SG_ID is required"
            exit 1
        fi
        echo "Removing inbound rule from ${SG_ID}:"
        echo "  Port: ${PORT}, Protocol: ${PROTOCOL}, CIDR: ${CIDR}"
        aws ec2 revoke-security-group-ingress \
            --group-id "$SG_ID" \
            --protocol "$PROTOCOL" \
            --port "$PORT" \
            --cidr "$CIDR" \
            --output table
        echo "Rule removed successfully!"
        ;;

    *)
        echo "Unknown action: $ACTION"
        echo "Usage: ACTION=list|add-rule|remove-rule"
        exit 1
        ;;
esac

echo ""
echo "============================================"
echo "  Operation complete!"
echo "============================================"
