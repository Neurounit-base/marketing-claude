#!/usr/bin/env bash
set -e

# Marketing Claude Skills — Installer
# https://github.com/Neurounit-base/marketing-claude

SKILLS_DIR="$HOME/.claude/skills"
REPO_URL="https://github.com/Neurounit-base/marketing-claude"
RAW_BASE="https://raw.githubusercontent.com/Neurounit-base/marketing-claude/main"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Marketing Claude Skills — Installer v1.0   ║${NC}"
echo -e "${BLUE}║          by Neurounit  ·  59 skills           ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -d "$SCRIPT_DIR/skills" ]; then
    LOCAL_INSTALL=true
    echo -e "${GREEN}✓ Local install detected${NC}"
else
    LOCAL_INSTALL=false
    echo -e "${YELLOW}→ Remote install (downloading from GitHub)${NC}"
fi

# 1. Create base skills directory
echo ""
echo -e "${BLUE}[1/4] Preparing directories...${NC}"
mkdir -p "$SKILLS_DIR"
echo -e "${GREEN}✓ $SKILLS_DIR${NC}"

# 2. Install all skill subdirectories
echo ""
echo -e "${BLUE}[2/4] Installing 59 skills...${NC}"

SKILLS=(
  ab-testing ad-creative ads ai-seo analytics aso
  churn-prevention co-marketing cold-email community-marketing
  competitor-profiling competitors content-strategy copy-editing
  copywriting cro customer-research directory-submissions
  emails free-tools image launch lead-magnets
  market-ads market-audit market-brand market-competitors
  market-copy market-emails market-funnel market-landing
  market-launch market-proposal market-report market-report-pdf
  market-seo market-social marketing marketing-ideas
  marketing-plan marketing-psychology onboarding paywalls
  popups pricing product-marketing programmatic-seo
  prospecting referrals revops sales-enablement schema
  seo-audit signup site-architecture sms social video
)

installed=0
failed=0

for skill in "${SKILLS[@]}"; do
  dest="$SKILLS_DIR/$skill"
  mkdir -p "$dest"

  if [ "$LOCAL_INSTALL" = true ]; then
    src="$SCRIPT_DIR/skills/$skill"
    if [ -d "$src" ]; then
      cp -r "$src/"* "$dest/"
      echo -e "  ${GREEN}✓${NC} $skill"
      ((installed++))
    else
      echo -e "  ${RED}✗${NC} $skill (not found locally)"
      ((failed++))
    fi
  else
    skill_url="$RAW_BASE/skills/$skill/SKILL.md"
    if curl -sSf "$skill_url" -o "$dest/SKILL.md" 2>/dev/null; then
      echo -e "  ${GREEN}✓${NC} $skill"
      ((installed++))
    else
      echo -e "  ${RED}✗${NC} $skill (download failed)"
      ((failed++))
    fi
  fi
done

echo ""
echo -e "${GREEN}✓ Installed: $installed skills${NC}"
[ "$failed" -gt 0 ] && echo -e "${RED}✗ Failed: $failed skills${NC}"

# 3. Install auto-routing hook
echo ""
echo -e "${BLUE}[3/4] Installing auto-routing hook...${NC}"

HOOKS_DIR="$HOME/.claude/hooks"
mkdir -p "$HOOKS_DIR"

cat > "$HOOKS_DIR/marketing-router.sh" << 'HOOK_EOF'
#!/usr/bin/env bash
# Marketing skill auto-router
# Detects writing/marketing context and suggests the right skill

PROMPT="${1:-}"

# Writing & content triggers
if echo "$PROMPT" | grep -qiE "напиш|пост|текст|копирайт|лендинг|оффер|заголовок|слоган|описан|контент"; then
  echo '[SKILL HINT] Writing context detected → skills active: /copywriting /social /copy-editing'
fi

# Email triggers
if echo "$PROMPT" | grep -qiE "email|письм|рассылк|email-цепочк|drip|onboarding"; then
  echo '[SKILL HINT] Email context → /emails /cold-email /market-emails'
fi

# Ad triggers
if echo "$PROMPT" | grep -qiE "реклам|объявлен|креатив|ads|таргет|баннер"; then
  echo '[SKILL HINT] Ads context → /ad-creative /ads /market-ads'
fi

# SEO triggers
if echo "$PROMPT" | grep -qiE "seo|поиск|ключевые слова|оптимизац|трафик|keyword"; then
  echo '[SKILL HINT] SEO context → /seo-audit /ai-seo /content-strategy'
fi

# Strategy triggers
if echo "$PROMPT" | grep -qiE "стратег|позиционирован|конкурент|анализ рынк|маркетинг-план"; then
  echo '[SKILL HINT] Strategy context → /marketing-plan /product-marketing /competitor-profiling'
fi

exit 0
HOOK_EOF

chmod +x "$HOOKS_DIR/marketing-router.sh"
echo -e "${GREEN}✓ Hook installed: $HOOKS_DIR/marketing-router.sh${NC}"

# 4. Register hook in settings.json
echo ""
echo -e "${BLUE}[4/4] Registering hook in Claude settings...${NC}"

SETTINGS_FILE="$HOME/.claude/settings.json"

if [ ! -f "$SETTINGS_FILE" ]; then
  echo '{}' > "$SETTINGS_FILE"
fi

# Use Python to safely merge hook into settings.json
python3 << PYEOF
import json, os

settings_path = os.path.expanduser("~/.claude/settings.json")
hooks_path = os.path.expanduser("~/.claude/hooks/marketing-router.sh")

with open(settings_path, 'r') as f:
    settings = json.load(f)

hook_entry = {
    "matcher": ".*",
    "hooks": [{
        "type": "command",
        "command": f"bash {hooks_path} \"\$PROMPT\""
    }]
}

if "hooks" not in settings:
    settings["hooks"] = {}

if "UserPromptSubmit" not in settings["hooks"]:
    settings["hooks"]["UserPromptSubmit"] = []

# Avoid duplicate
existing = settings["hooks"]["UserPromptSubmit"]
already = any("marketing-router" in str(h) for h in existing)

if not already:
    settings["hooks"]["UserPromptSubmit"].append(hook_entry)
    with open(settings_path, 'w') as f:
        json.dump(settings, f, indent=2, ensure_ascii=False)
    print("✓ Hook registered in settings.json")
else:
    print("⚠ Hook already registered (skipped)")
PYEOF

# Done
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║          Installation Complete! ✓             ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${BLUE}Quick start:${NC}"
echo ""
echo -e "  ${YELLOW}1. Restart Claude Code${NC}"
echo ""
echo -e "  ${YELLOW}2. Set up your product context (do this first!):${NC}"
echo -e "     /product-marketing"
echo ""
echo -e "  ${YELLOW}3. Start writing:${NC}"
echo -e "     /copywriting  — landing page copy"
echo -e "     /social       — Telegram / Instagram post"
echo -e "     /emails       — email sequence"
echo -e "     /cold-email   — B2B outreach"
echo -e "     /marketing    — full skill directory"
echo ""
echo -e "  📖 Docs: $REPO_URL"
echo ""
