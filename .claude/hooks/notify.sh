#!/bin/bash
# Notification hook: send webhook on important events.
# Configure NOTIFY_WEBHOOK_URL environment variable to enable.

[ -z "$NOTIFY_WEBHOOK_URL" ] && exit 0

EVENT="${1:-unknown}"
MESSAGE="${2:-Claude Code notification}"

# Validate webhook URL (must be https://)
case "$NOTIFY_WEBHOOK_URL" in
    https://*) ;;
    *) exit 0 ;;
esac

# Build JSON safely with jq if available, fallback to printf with escaping
if command -v jq >/dev/null 2>&1; then
    PAYLOAD=$(jq -nc \
        --arg event "$EVENT" \
        --arg message "$MESSAGE" \
        --arg project "tui-aws" \
        --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
        '{event: $event, message: $message, project: $project, timestamp: $ts}')
else
    # Escape double quotes and backslashes for safe JSON
    ESC_EVENT=$(printf '%s' "$EVENT" | sed 's/\\/\\\\/g; s/"/\\"/g')
    ESC_MESSAGE=$(printf '%s' "$MESSAGE" | sed 's/\\/\\\\/g; s/"/\\"/g')
    PAYLOAD="{\"event\":\"$ESC_EVENT\",\"message\":\"$ESC_MESSAGE\",\"project\":\"tui-aws\",\"timestamp\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"}"
fi

# Send webhook (non-blocking, best-effort)
curl -s -X POST "$NOTIFY_WEBHOOK_URL" \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD" \
    --max-time 5 \
    >/dev/null 2>&1 &

exit 0
