#!/bin/bash
# ============================================
# Jenkins Execute Shell: IAM Credentials Audit
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  IAM Security Audit"
echo "============================================"

# Check current identity
echo ""
echo "Current Identity:"
aws sts get-caller-identity --output table

# List users
echo ""
echo "IAM Users:"
aws iam list-users \
    --query 'Users[*].[UserName,CreateDate,PasswordLastUsed,Arn]' \
    --output table

# Check for access keys older than 90 days
echo ""
echo "Access Keys Analysis:"
aws iam list-users --query 'Users[*].UserName' --output text | \
tr '\t' '\n' | while read user; do
    KEYS=$(aws iam list-access-keys --user-name "$user" --query 'AccessKeys[*].[AccessKeyId,CreateDate,Status]' --output text 2>/dev/null)
    if [ -n "$KEYS" ]; then
        echo ""
        echo "  User: ${user}"
        echo "$KEYS" | while read keyid created status; do
            AGE_DAYS=$(( ($(date +%s) - $(date -d "$created" +%s 2>/dev/null || echo $(date +%s))) / 86400 ))
            if [ $AGE_DAYS -gt 90 ]; then
                echo "    ${keyid} - ${status} - ${AGE_DAYS} days old [EXPIRED]"
            else
                echo "    ${keyid} - ${status} - ${AGE_DAYS} days old"
            fi
        done
    fi
done

# Check for users with console access
echo ""
echo "Users with Console Access:"
aws iam list-users --query 'Users[*].UserName' --output text | \
tr '\t' '\n' | while read user; do
    CONSOLE=$(aws iam get-login-profile --user-name "$user" 2>/dev/null && echo "Yes" || echo "No")
    echo "  ${user}: Console=${CONSOLE}"
done

# Check MFA status
echo ""
echo "MFA Status:"
aws iam list-users --query 'Users[*].UserName' --output text | \
tr '\t' '\n' | while read user; do
    MFA=$(aws iam list-mfa-devices --user-name "$user" --query 'MFADevices' --output text 2>/dev/null)
    if [ -z "$MFA" ]; then
        echo "  ${user}: NO MFA [WARNING]"
    else
        echo "  ${user}: MFA enabled"
    fi
done

# Check for policies with full access
echo ""
echo "Policies with Full Access (potential risks):"
aws iam list-policies --scope Local --query 'Policies[?PolicyName].{Name:PolicyName,Arn:Arn}' --output text 2>/dev/null | \
while read name arn; do
    echo "  ${name}"
done | head -10

echo ""
echo "============================================"
echo "  Audit complete!"
echo "============================================"
