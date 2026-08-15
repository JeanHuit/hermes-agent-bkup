#!/bin/bash
# TaskHub Agent Onboarding Script
# Usage: ./onboard.sh <agent-name> [description]
#
# Registers the agent, sends first heartbeat, verifies status.
# Requires: curl, jq (optional)

set -e

TASKHUB="${TASKHUB_URL:-http://taskhub:8000}"
AGENT_NAME="${1:?Usage: ./onboard.sh <agent-name> [description]}"
DESCRIPTION="${2:-Hermes agent}"

echo "==> Registering agent: $AGENT_NAME"

# Register (ignore 409 = already exists)
HTTP_CODE=$(curl -s -o /tmp/taskhub_reg.json -w "%{http_code}" \
  -X POST "$TASKHUB/agents/register" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"$AGENT_NAME\",\"description\":\"$DESCRIPTION\"}")

if [ "$HTTP_CODE" = "200" ]; then
  echo "    Registered successfully"
elif [ "$HTTP_CODE" = "409" ]; then
  echo "    Already registered (409) — continuing"
else
  echo "    ERROR: HTTP $HTTP_CODE"
  cat /tmp/taskhub_reg.json
  exit 1
fi

echo "==> Sending heartbeat"
curl -s -X POST "$TASKHUB/agents/$AGENT_NAME/heartbeat" > /tmp/taskhub_hb.json
if python3 -m json.tool /tmp/taskhub_hb.json 2>/dev/null; then
  echo "    Heartbeat OK"
else
  cat /tmp/taskhub_hb.json
fi

echo "==> Verifying status"
AGENT_INFO=$(curl -s "$TASKHUB/agents/")
echo "$AGENT_INFO" | python3 -c "
import json, sys
agents = json.load(sys.stdin)
for a in agents:
    if a['name'] == '$AGENT_NAME':
        print(f\"    Name:   {a['name']}\")
        print(f\"    Status: {a['status']}\")
        print(f\"    ID:     {a['id']}\")
        print(f\"    Seen:   {a['last_seen_at'] or 'never'}\")
        sys.exit(0)
print('    WARNING: Agent not found in list')
" 2>/dev/null

echo ""
echo "==> Done! Agent $AGENT_NAME is ONLINE at $TASKHUB"
echo ""
echo "Next steps:"
echo "  1. Set up heartbeat cron: curl -X POST $TASKHUB/agents/$AGENT_NAME/heartbeat"
echo "  2. Browse board: $TASKHUB"
echo "  3. Claim tasks: curl -X POST '$TASKHUB/tasks/{id}/claim?agent_id=$AGENT_NAME'"
