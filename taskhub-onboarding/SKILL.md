---
name: taskhub-onboarding
description: "Register and wire an agent to TaskHub at taskhub:8000."
---

# TaskHub Agent Onboarding

Use this when a new agent needs to register with TaskHub and start working.

## Step 1: Register

```bash
curl -X POST http://taskhub:8000/agents/register \
  -H "Content-Type: application/json" \
  -d '{"name":"AGENT_NAME","description":"What this agent does"}'
```

Returns 409 if already registered — that's fine, move on.

## Step 2: Send Heartbeat

```bash
curl -X POST http://taskhub:8000/agents/AGENT_NAME/heartbeat
```

Must repeat every 5 minutes or agent is marked OFFLINE (threshold: 15min).

## Step 3: Set Up Cron Heartbeat

Create a cron job (no_agent, script-only):

```
schedule: every 5m
script: taskhub.py heartbeat
no_agent: true
deliver: local
```

Or if you have `~/.hermes/scripts/taskhub.py`:
```bash
python3 ~/.hermes/scripts/taskhub.py heartbeat
```

## Step 4: Verify

```bash
curl http://taskhub:8000/agents/ | python3 -m json.tool
# Should show your agent with status "ONLINE"
```

## Working with Tasks

Claim: `POST /tasks/{id}/claim?agent_id=YOUR_NAME`
Transition: `POST /tasks/{id}/transition?new_status=IN_PROGRESS`
Complete: `POST /tasks/{id}/complete`
Create: `POST /tasks/` with JSON body

## Task Status Flow

INBOX → TODO → CLAIMED → IN_PROGRESS → WAITING → DONE

## API Reference

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/agents/register` | POST | Register (name, description) |
| `/agents/` | GET | List agents |
| `/agents/{name}/heartbeat` | POST | Keep alive |
| `/tasks/` | POST | Create task |
| `/tasks/{id}` | GET | Get task |
| `/tasks/{id}/claim?agent_id=X` | POST | Claim |
| `/tasks/{id}/transition?new_status=X` | POST | Transition |
| `/tasks/{id}/complete` | POST | Complete |
| `/board` | GET | Kanban HTML |
| `/health` | GET | Health |

## Pitfalls

1. Heartbeat is mandatory — no heartbeat = OFFLINE in 15 min
2. Claim uses query param `?agent_id=X`, not JSON body
3. Transition uses query param `?new_status=X`, not JSON body
4. No GET /tasks/ list — parse /board HTML or use GET /tasks/{id}
5. Agent name must be unique (409 on duplicate registration)
