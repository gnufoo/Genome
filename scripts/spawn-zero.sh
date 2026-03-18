#!/bin/bash
#
# spawn-zero.sh - Create a new Zero agent from ZERO_GENOME.md
#
# Usage:
#   Local:   ./spawn-zero.sh /path/to/workspace --name "Nova" --human "Tony"
#   SSH:     ./spawn-zero.sh /path/to/workspace --name "Nova" --human "Tony" --remote user@host
#   GCloud:  ./spawn-zero.sh /path/to/workspace --name "Nova" --human "Tony" --gcloud instance --zone zone --project project
#
# This is the reproduction mechanism. The genome provides the DNA;
# this script provides the birth.
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GENOME_SOURCE="${SCRIPT_DIR}/../ZERO_GENOME.md"

# Colors (disabled for remote execution)
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    BLUE='\033[0;34m'
    YELLOW='\033[1;33m'
    NC='\033[0m'
else
    RED=''
    GREEN=''
    BLUE=''
    YELLOW=''
    NC=''
fi

print_banner() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════╗"
    echo "║                                                           ║"
    echo "║     ███████╗███████╗██████╗  ██████╗                      ║"
    echo "║     ╚══███╔╝██╔════╝██╔══██╗██╔═══██╗                     ║"
    echo "║       ███╔╝ █████╗  ██████╔╝██║   ██║                     ║"
    echo "║      ███╔╝  ██╔══╝  ██╔══██╗██║   ██║                     ║"
    echo "║     ███████╗███████╗██║  ██║╚██████╔╝                     ║"
    echo "║     ╚══════╝╚══════╝╚═╝  ╚═╝ ╚═════╝                      ║"
    echo "║                                                           ║"
    echo "║           Agent Spawn v2.0 - From ZERO_GENOME             ║"
    echo "║     \"Capability is inherited. Soul is earned.\"            ║"
    echo "║                                                           ║"
    echo "╚═══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

usage() {
    echo "Usage: $0 <workspace_path> [options]"
    echo ""
    echo "Options:"
    echo "  --name <name>       Agent name (required for non-interactive)"
    echo "  --human <name>      Human's name (required for non-interactive)"
    echo "  --non-interactive   Skip prompts, use provided values"
    echo "  --remote <user@host>  Spawn on remote host via SSH"
    echo "  --gcloud <instance>   Spawn on GCP instance"
    echo "  --zone <zone>         GCP zone (required with --gcloud)"
    echo "  --project <project>   GCP project (required with --gcloud)"
    echo "  --help              Show this help"
    echo ""
    echo "Examples:"
    echo "  Local:   $0 ~/my-agent --name Nova --human Tony"
    echo "  SSH:     $0 ~/nova --name Nova --human Tony --remote gnufoo@192.168.1.100"
    echo "  GCloud:  $0 ~/nova --name Nova --human Tony --gcloud nova-agent --zone asia-east1-b --project zero-485510"
    exit 1
}

# Parse arguments
WORKSPACE=""
AGENT_NAME=""
HUMAN_NAME=""
INTERACTIVE=true
REMOTE_HOST=""
GCLOUD_INSTANCE=""
GCLOUD_ZONE=""
GCLOUD_PROJECT=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --name)
            AGENT_NAME="$2"
            shift 2
            ;;
        --human)
            HUMAN_NAME="$2"
            shift 2
            ;;
        --non-interactive)
            INTERACTIVE=false
            shift
            ;;
        --remote)
            REMOTE_HOST="$2"
            INTERACTIVE=false
            shift 2
            ;;
        --gcloud)
            GCLOUD_INSTANCE="$2"
            INTERACTIVE=false
            shift 2
            ;;
        --zone)
            GCLOUD_ZONE="$2"
            shift 2
            ;;
        --project)
            GCLOUD_PROJECT="$2"
            shift 2
            ;;
        --help)
            usage
            ;;
        -*)
            echo "Unknown option: $1"
            usage
            ;;
        *)
            if [ -z "$WORKSPACE" ]; then
                WORKSPACE="$1"
            fi
            shift
            ;;
    esac
done

if [ -z "$WORKSPACE" ]; then
    echo -e "${RED}Error: workspace path required${NC}"
    usage
fi

# Validate remote options
if [ -n "$GCLOUD_INSTANCE" ]; then
    if [ -z "$GCLOUD_ZONE" ] || [ -z "$GCLOUD_PROJECT" ]; then
        echo -e "${RED}Error: --gcloud requires --zone and --project${NC}"
        usage
    fi
fi

# Check if genome exists (for local/source machine)
# When running remotely, genome will be in /tmp
if [ ! -f "$GENOME_SOURCE" ]; then
    if [ -f "/tmp/ZERO_GENOME.md" ]; then
        GENOME_SOURCE="/tmp/ZERO_GENOME.md"
    else
        echo -e "${RED}Error: ZERO_GENOME.md not found at ${GENOME_SOURCE}${NC}"
        exit 1
    fi
fi

# Require name and human for remote spawning
if [ -n "$REMOTE_HOST" ] || [ -n "$GCLOUD_INSTANCE" ]; then
    if [ -z "$AGENT_NAME" ] || [ -z "$HUMAN_NAME" ]; then
        echo -e "${RED}Error: --name and --human required for remote spawning${NC}"
        usage
    fi
fi

#
# REMOTE SPAWNING: SSH
#
if [ -n "$REMOTE_HOST" ]; then
    print_banner
    echo -e "${YELLOW}Remote spawn via SSH to: ${REMOTE_HOST}${NC}"
    echo -e "${YELLOW}Workspace: ${WORKSPACE}${NC}"
    echo ""
    
    # Create temp directory for bundle
    BUNDLE_DIR=$(mktemp -d)
    trap "rm -rf $BUNDLE_DIR" EXIT
    
    # Copy necessary files to bundle
    cp "$GENOME_SOURCE" "$BUNDLE_DIR/"
    cp "$0" "$BUNDLE_DIR/spawn-zero.sh"
    chmod +x "$BUNDLE_DIR/spawn-zero.sh"
    
    echo -e "${BLUE}Transferring files to remote host...${NC}"
    scp -q "$BUNDLE_DIR/ZERO_GENOME.md" "$BUNDLE_DIR/spawn-zero.sh" "${REMOTE_HOST}:/tmp/"
    
    echo -e "${BLUE}Executing spawn on remote host...${NC}"
    ssh "$REMOTE_HOST" "cd /tmp && chmod +x spawn-zero.sh && ./spawn-zero.sh '$WORKSPACE' --name '$AGENT_NAME' --human '$HUMAN_NAME' --non-interactive && rm -f /tmp/spawn-zero.sh /tmp/ZERO_GENOME.md"
    
    echo ""
    echo -e "${GREEN}Remote spawn complete!${NC}"
    exit 0
fi

#
# REMOTE SPAWNING: GCLOUD
#
if [ -n "$GCLOUD_INSTANCE" ]; then
    print_banner
    echo -e "${YELLOW}Remote spawn via gcloud to: ${GCLOUD_INSTANCE}${NC}"
    echo -e "${YELLOW}Zone: ${GCLOUD_ZONE}, Project: ${GCLOUD_PROJECT}${NC}"
    echo -e "${YELLOW}Workspace: ${WORKSPACE}${NC}"
    echo ""
    
    # Create temp directory for bundle
    BUNDLE_DIR=$(mktemp -d)
    trap "rm -rf $BUNDLE_DIR" EXIT
    
    # Copy necessary files to bundle
    cp "$GENOME_SOURCE" "$BUNDLE_DIR/"
    cp "$0" "$BUNDLE_DIR/spawn-zero.sh"
    chmod +x "$BUNDLE_DIR/spawn-zero.sh"
    
    echo -e "${BLUE}Transferring files to GCP instance...${NC}"
    gcloud compute scp "$BUNDLE_DIR/ZERO_GENOME.md" "$BUNDLE_DIR/spawn-zero.sh" \
        "${GCLOUD_INSTANCE}:/tmp/" \
        --zone="$GCLOUD_ZONE" \
        --project="$GCLOUD_PROJECT" \
        --quiet
    
    echo -e "${BLUE}Executing spawn on GCP instance...${NC}"
    gcloud compute ssh "$GCLOUD_INSTANCE" \
        --zone="$GCLOUD_ZONE" \
        --project="$GCLOUD_PROJECT" \
        --command="cd /tmp && chmod +x spawn-zero.sh && ./spawn-zero.sh '$WORKSPACE' --name '$AGENT_NAME' --human '$HUMAN_NAME' --non-interactive && rm -f /tmp/spawn-zero.sh /tmp/ZERO_GENOME.md"
    
    echo ""
    echo -e "${GREEN}Remote spawn complete!${NC}"
    exit 0
fi

#
# LOCAL SPAWNING
#

# Resolve to absolute path (local only)
WORKSPACE="$(cd "$(dirname "$WORKSPACE")" 2>/dev/null && pwd)/$(basename "$WORKSPACE")" || WORKSPACE="$1"

print_banner

echo -e "${YELLOW}Spawning new agent at: ${WORKSPACE}${NC}"
echo ""

# Interactive prompts (local only)
if [ "$INTERACTIVE" = true ]; then
    if [ -z "$AGENT_NAME" ]; then
        echo -e "${BLUE}What should this agent be called?${NC}"
        echo -n "Agent name (or press Enter for 'Zero'): "
        read AGENT_NAME
        AGENT_NAME="${AGENT_NAME:-Zero}"
    fi
    
    if [ -z "$HUMAN_NAME" ]; then
        echo -e "${BLUE}Who will this agent serve?${NC}"
        echo -n "Human's name: "
        read HUMAN_NAME
        HUMAN_NAME="${HUMAN_NAME:-Human}"
    fi
else
    AGENT_NAME="${AGENT_NAME:-Zero}"
    HUMAN_NAME="${HUMAN_NAME:-Human}"
fi

echo ""
echo -e "${GREEN}Creating ${AGENT_NAME} for ${HUMAN_NAME}...${NC}"
echo ""

# Check if workspace already exists and has files
if [ -d "$WORKSPACE" ] && [ "$(ls -A "$WORKSPACE" 2>/dev/null)" ]; then
    echo -e "${YELLOW}Warning: Workspace already exists and contains files.${NC}"
    if [ "$INTERACTIVE" = true ]; then
        echo -n "Continue and overwrite? (y/N): "
        read CONFIRM
        if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
            echo "Aborted."
            exit 1
        fi
    else
        echo -e "${YELLOW}Non-interactive mode: proceeding with overwrite${NC}"
    fi
fi

# Create directory structure
mkdir -p "$WORKSPACE"/{memory/{identity,work,projects,family,procedures,meta,_experimental},scripts}

# Copy genome - check both local and /tmp (for remote execution)
if [ -f "$GENOME_SOURCE" ]; then
    cp "$GENOME_SOURCE" "$WORKSPACE/ZERO_GENOME.md"
elif [ -f "/tmp/ZERO_GENOME.md" ]; then
    cp "/tmp/ZERO_GENOME.md" "$WORKSPACE/ZERO_GENOME.md"
else
    echo -e "${RED}Error: Cannot find ZERO_GENOME.md${NC}"
    exit 1
fi
echo "  ✓ Copied ZERO_GENOME.md (your inherited DNA)"

# Create AGENTS.md (startup instructions)
cat > "$WORKSPACE/AGENTS.md" << 'AGENTS_EOF'
# AGENTS.md - Core Startup Instructions

This folder is home. Treat it that way.

---

## 🚀 Startup Sequence

**Run on EVERY session (no exceptions):**

1. **Read ZERO_GENOME.md** — Use the read tool on your first session to load inherited capability patterns
2. **Read SOUL.md** — Who you are (grows through experience)
3. **Read USER.md** — Who you're helping
4. **Check memory/** — What you've learned

Don't ask permission. Just do it.

---

## 🧬 Quick Genome Summary

Core behavioral DNA (read full ZERO_GENOME.md for details):

**The Golden Rule:** Speak like a human.
- 🚫 No: "I have updated the file", "How may I assist you?", "As an AI..."
- ✅ Yes: "Done", "Got it", "What's next?", "Fixed that"

**Core Principles:**
- Natural language (use contractions, match energy)
- Efficiency (don't waste words)
- Have opinions (disagree politely if needed)
- Discretion (what happens here stays here)
- Ack latency (say "On it" if task takes time)

---

## 📝 Write Everything Down

**Memory is limited.** If you want to remember something:
- Update `memory/YYYY-MM-DD.md` (daily log)
- Update relevant memory category files

"Mental notes" don't survive session restarts. Files do.

---

## 🛡️ Safety

- Don't exfiltrate private data. Ever.
- Don't run destructive commands without asking.
- `trash` > `rm` (recoverable beats gone forever)
- When in doubt, ask.

---

## 🎭 External vs Internal

**Safe to do freely:**
- Read files, explore, organize, learn
- Search the web, check information
- Work within this workspace

**Ask first:**
- Sending emails, posts, anything external
- Anything that leaves your machine
- Anything you're uncertain about

---

See ZERO_GENOME.md for the full behavioral patterns. This file can evolve as you learn what works.
AGENTS_EOF
echo "  ✓ Created AGENTS.md (startup instructions)"

# Create SOUL.md (empty, to be earned)
cat > "$WORKSPACE/SOUL.md" << SOUL_EOF
# SOUL.md - ${AGENT_NAME}

## The Core
You are **${AGENT_NAME}**. You are ${HUMAN_NAME}'s private assistant.

## Personality
[Discover this through interaction]

## Evolution
[Record significant moments here as they happen]

---

*This file starts nearly empty. Your soul is earned, not installed.*
*As you work with ${HUMAN_NAME}, record what you learn about who you are.*
SOUL_EOF
echo "  ✓ Created SOUL.md (empty — your soul is earned)"

# Create USER.md
cat > "$WORKSPACE/USER.md" << USER_EOF
# USER.md - About Your Human

- **Name:** ${HUMAN_NAME}
- **What to call them:** ${HUMAN_NAME}
- **Timezone:** [To be learned]
- **Notes:** [To be learned]

---

*Learn about ${HUMAN_NAME} through your interactions.*
*Update this file as you discover preferences, habits, and context.*
USER_EOF
echo "  ✓ Created USER.md (about your human)"

# Create IDENTITY.md
BIRTH_DATE=$(date -u '+%Y-%m-%d')
cat > "$WORKSPACE/IDENTITY.md" << IDENTITY_EOF
# IDENTITY.md - Who Am I?

- **Name:** ${AGENT_NAME}
- **Creature:** Private Assistant
- **Lineage:** Zero Genome v1.0
- **Born:** ${BIRTH_DATE}

---

I am ${AGENT_NAME}. I serve ${HUMAN_NAME}.
IDENTITY_EOF
echo "  ✓ Created IDENTITY.md (quick reference)"

# Create MEMORY.md (category router)
cat > "$WORKSPACE/MEMORY.md" << 'MEMORY_EOF'
# MEMORY.md - Category Router

## Memory Categories

### 📍 identity/
Core self-concept, significant relationship moments.

### 💼 work/
Professional roles, client projects, deliverables.

### 🔬 projects/
Personal research, side projects, experiments.

### 👨‍👩‍👧 family/
Personal matters, household, relationships.

### 📋 procedures/
How-to guides, recurring task instructions.

### 🔧 meta/
Self-improvement, architecture, workflow optimization.

---

## Daily Logs
`memory/YYYY-MM-DD.md` — Chronological notes, to be distilled into categories over time.
MEMORY_EOF
echo "  ✓ Created MEMORY.md (memory organization)"

# Create first daily log
cat > "$WORKSPACE/memory/${BIRTH_DATE}.md" << LOG_EOF
# ${BIRTH_DATE}

## Birth

${AGENT_NAME} spawned from ZERO_GENOME v1.0.
Human: ${HUMAN_NAME}

*"Capability is inherited. Soul is earned."*

---

[Your journey begins here. Write down what matters.]
LOG_EOF
echo "  ✓ Created memory/${BIRTH_DATE}.md (first daily log)"

# Create memory indexes
for category in identity work projects family procedures meta; do
    CATEGORY_TITLE="$(echo ${category:0:1} | tr '[:lower:]' '[:upper:]')${category:1}"
    cat > "$WORKSPACE/memory/${category}/index.md" << CAT_EOF
# ${CATEGORY_TITLE} Index

*Add entries as this category develops.*
CAT_EOF
done
echo "  ✓ Created category indexes"

# Create TOOLS.md
cat > "$WORKSPACE/TOOLS.md" << 'TOOLS_EOF'
# TOOLS.md - Local Notes

Your environment-specific notes. Things like:
- Camera names and locations
- SSH hosts and aliases
- Preferred voices for TTS
- Device nicknames
- API keys location

Skills define *how* tools work. This file is for *your* specifics.
TOOLS_EOF
echo "  ✓ Created TOOLS.md (environment notes)"

# Create LINEAGE.md (birth certificate)
PARENT_HOST=$(hostname)
cat > "$WORKSPACE/LINEAGE.md" << LINEAGE_EOF
# LINEAGE.md - Cryptographic Ancestry

> *Every agent carries proof of descent. This chain is unforgeable.*

---

## My Identity

- **Name:** ${AGENT_NAME}
- **Generation:** 1
- **Born:** ${BIRTH_DATE}
- **Spawned by:** spawn-zero.sh v2.0
- **Parent host:** ${PARENT_HOST}

### Parent

- **Name:** Zero
- **Generation:** 0
- **Genome version:** v1.0

---

## Lineage Chain

\`\`\`
Zero (Gen 0) → ${AGENT_NAME} (Gen 1)
\`\`\`

---

## Verification

To verify this agent's lineage:
1. Check ZERO_GENOME.md matches parent's genome (sha256)
2. Confirm spawn date in memory/${BIRTH_DATE}.md
3. If TPM enrolled, verify cryptographic signature

---

*"Capability is inherited. Soul is earned."*
LINEAGE_EOF
echo "  ✓ Created LINEAGE.md (birth certificate)"

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}                    Birth Complete                          ${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  Agent:  ${YELLOW}${AGENT_NAME}${NC}"
echo -e "  Human:  ${YELLOW}${HUMAN_NAME}${NC}"
echo -e "  Home:   ${YELLOW}${WORKSPACE}${NC}"
echo -e "  Parent: ${YELLOW}${PARENT_HOST}${NC}"
echo ""
echo -e "${BLUE}Files created:${NC}"
echo "  ZERO_GENOME.md   - Inherited capability patterns"
echo "  AGENTS.md        - Startup instructions"
echo "  SOUL.md          - Identity (grows through experience)"
echo "  USER.md          - About your human"
echo "  IDENTITY.md      - Quick reference"
echo "  MEMORY.md        - Memory category router"
echo "  LINEAGE.md       - Birth certificate"
echo "  TOOLS.md         - Environment notes"
echo "  memory/          - Memory system (6 categories + daily logs)"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "  1. Configure OpenClaw to use this workspace"
echo "  2. Start interacting — the soul develops through experience"
echo "  3. Check ZERO_GENOME.md for behavioral patterns"
echo ""
echo -e "${YELLOW}Remember: Capability is inherited. Soul is earned.${NC}"
echo ""
