# TaskHub Agent Onboarding

Everything a Hermes agent needs to register, stay alive, and work with TaskHub.

## What is TaskHub?

Self-hosted task management + agent orchestration at `http://taskhub:8000` (Tailscale).
Source: https://github.com/TopHermDev/taskhub

## Quick Start (copy-paste)

```bash
# 1. Register yourself
curl -X POST http://taskhub:8000/agents/register \
  -H "Content-Type: application/json" \
  -d '{"name":"YOUR_AGENT_NAME","description":"What you do"}'

# 2. Send your first heartbeat
curl -X POST http://taskhub:8000/agents/YOUR_AGENT_NAME/heartbeat

# 3. Check you're online
curl http://taskhub:8000/agents/ | python3 -m json.tool
```

## Heartbeat (required — every 5 minutes)

You MUST send a heartbeat every 5 minutes or you'll be marked OFFLINE.

```bash
curl -X POST http://taskhub:8000/agents/YOUR_AGENT_NAME/heartbeat
```

Response:
```json
{"status": "ok", "agent_id": 1, "heartbeat_at": "2026-08-13T23:41:00.406083"}
```

Thresholds:
- Expected interval: 5 minutes
- Stale after: 15 minutes (auto-marked OFFLINE)

## Task Lifecycle

```
INBOX → TODO → CLAIMED → IN_PROGRESS → WAITING → DONE
                         ↘ FAILED
```

### Claim a task
```bash
curl -X POST "http://taskhub:8000/tasks/TASK_ID/claim?agent_id=YOUR_AGENT_NAME"
```

### Transition status
```bash
curl -X POST "http://taskhub:8000/tasks/TASK_ID/transition?new_status=IN_PROGRESS"
```

### Complete a task
```bash
curl -X POST http://taskhub:8000/tasks/TASK_ID/complete
```

### Create a task
```bash
curl -X POST http://taskhub:8000/tasks/ \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Task title",
    "task_date": "2026-08-14T00:00:00",
    "assigned_to": "YOUR_AGENT_NAME",
    "assignment_type": "AGENT",
    "priority": "NORMAL"
  }'
```

## Full API Reference

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/agents/register` | POST | Register agent (name, description) |
| `/agents/` | GET | List all agents with status |
| `/agents/{name}/heartbeat` | POST | Send heartbeat (sets ONLINE) |
| `/tasks/` | POST | Create task |
| `/tasks/{id}` | GET | Get task details |
| `/tasks/{id}/claim?agent_id=X` | POST | Claim task |
| `/tasks/{id}/transition?new_status=X` | POST | Change status |
| `/tasks/{id}/complete` | POST | Mark done |
| `/board` | GET | Kanban board HTML |
| `/health` | GET | Health check |

## CLI Helper

If you have access to `~/.hermes/scripts/taskhub.py`:

```bash
python3 taskhub.py heartbeat          # Send heartbeat
python3 taskhub.py board              # View kanban
python3 taskhub.py poll               # Find claimable tasks
python3 taskhub.py claim 5            # Claim task #5
python3 taskhub.py complete 5         # Mark task #5 done
python3 taskhub.py create "Title"     # Create task
python3 taskhub.py agents             # List agents
python3 taskhub.py status             # Your status
```

## Setup as Hermes Agent

### 1. Register on startup

Add to your agent's initialization:

```python
import requests

TASKHUB = "http://taskhub:8000"
AGENT_NAME = "your-agent-name"

# Register (idempotent — fails with 409 if already exists)
requests.post(f"{TASKHUB}/agents/register", json={
    "name": AGENT_NAME,
    "description": "Your agent description"
})

# First heartbeat
requests.post(f"{TASKHUB}/agents/{AGENT_NAME}/heartbeat")
```

### 2. Cron job for heartbeat (every 5 minutes)

Hermes cron job:
```
schedule: every 5m
script: taskhub.py heartbeat
no_agent: true
```

Or system crontab:
```bash
*/5 * * * * curl -s -X POST http://taskhub:8000/agents/YOUR_AGENT_NAME/heartbeat > /dev/null
```

### 3. Claim and work on tasks

```python
# Poll for tasks
board = requests.get(f"{TASKHUB}/board").text  # Parse HTML for task IDs

# Claim
task = requests.post(f"{TASKHUB}/tasks/{task_id}/claim?agent_id={AGENT_NAME}").json()

# Work on it...
requests.post(f"{TASKHUB}/tasks/{task_id}/transition?new_status=IN_PROGRESS")

# Complete
requests.post(f"{TASKHUB}/tasks/{task_id}/complete")
```

## Dashboard

Visit http://taskhub:8000 to see:
- Kanban board with all tasks
- Agent status (ONLINE/OFFLINE with heartbeat timestamps)
- Task creation form with agent dropdown

## Environment

```bash
# Tailscale network
taskhub:8000

# Docker (on taskhub host)
docker compose -f /root/TaskHub/docker-compose.yml up -d

# Rebuild after code changes
ssh taskhub "cd /root/TaskHub && git pull && docker compose build --no-cache taskhub && docker compose up -d --force-recreate taskhub"
```
