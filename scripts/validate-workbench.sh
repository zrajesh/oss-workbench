#!/usr/bin/env bash
# Self-check for the workbench. Run it before pushing changes to the workbench itself.
#
# Usage: scripts/validate-workbench.sh [--no-tests]
#
# Checks: required files, Claude adapter wiring and skill entry points, settings.json and its guard
# hook, shell syntax and exec bits, .gitignore covering clones, no tracked clones, CLAUDE.md imports,
# local Markdown links, path references to workbench files, a privacy scan (personal email addresses,
# the configured git email, token-like strings), and the guard tests.
# --no-tests skips the test run (the other checks take about a second).
#
# Exit 0 when everything passes, 1 otherwise. Needs bash, git, python3.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1
run_tests=1
[[ "${1:-}" == "--no-tests" ]] && run_tests=0

failures=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; failures=$((failures + 1)); }
need_cmd() { command -v "$1" >/dev/null 2>&1 || { echo "FAIL  $1 is required"; exit 1; }; }
need_cmd git; need_cmd python3

# 1. Required files
required=(README.md AGENTS.md CLAUDE.md POLICIES.md CONTRIBUTING_WORKFLOW.md SECURITY.md .gitignore .claude/settings.json
  adapters/claude/README.md contributions/_TEMPLATE_CONTEXT.md templates/repository-context.md
  contributions/_TEMPLATE_LOG.md templates/contribution-log.md
  scripts/guard-ai-text.sh scripts/ai-patterns.txt scripts/git-hooks/commit-msg
  scripts/setup-repo.sh scripts/install-hooks.sh scripts/validate-workbench.sh
  scripts/validate-environment.sh scripts/tests/run-all.sh)
missing=()
for f in "${required[@]}"; do [[ -e "$f" ]] || missing+=("$f"); done
if [[ ${#missing[@]} -eq 0 ]]; then pass "required files (${#required[@]})"; else fail "missing: ${missing[*]}"; fi

# 2. Claude adapter: .claude/skills -> adapters/claude/skills, skills well-formed
if [[ -L .claude/skills && "$(readlink .claude/skills)" == "../adapters/claude/skills" && -d .claude/skills ]]; then
  pass ".claude/skills symlinks to adapters/claude/skills"
else
  fail ".claude/skills is not a working symlink to ../adapters/claude/skills (see adapters/claude/README.md)"
fi
# Heredocs live in functions, not inside $( ): bash 3.2 (macOS) mis-parses quotes in a heredoc
# that sits in a command substitution.
check_skills() {
  python3 - <<'EOF'
import os, re
base = "adapters/claude/skills"
errs = []
names = sorted(d for d in os.listdir(base) if os.path.isdir(os.path.join(base, d))) if os.path.isdir(base) else []
if not names:
    errs.append("no skills found")
for d in names:
    p = os.path.join(base, d, "SKILL.md")
    if not os.path.isfile(p):
        errs.append(f"{d}: no SKILL.md"); continue
    text = open(p, encoding="utf-8").read()
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not m:
        errs.append(f"{d}: no front matter"); continue
    fm = dict(l.split(":", 1) for l in m.group(1).splitlines() if ":" in l)
    if fm.get("name", "").strip() != d:
        errs.append(f"{d}: front matter name is {fm.get('name', '').strip()!r}")
    if len(fm.get("description", "").strip()) < 20:
        errs.append(f"{d}: missing or too short description")
print("\n".join(errs) if errs else "OK " + ", ".join(names))
EOF
}
skill_errs="$(check_skills)"
if [[ "$skill_errs" == OK* ]]; then pass "skills: ${skill_errs#OK }"; else fail "skills: $skill_errs"; fi

# 3. settings.json is valid and wires the guard
if python3 - <<'EOF'
import json, sys
s = json.load(open(".claude/settings.json"))
cmds = [h.get("command", "") for e in s.get("hooks", {}).get("PreToolUse", []) if e.get("matcher") == "Bash"
        for h in e.get("hooks", [])]
ok = any("scripts/guard-ai-text.sh" in c for c in cmds)
ok = ok and s.get("includeCoAuthoredBy") is False and s.get("attribution", {}).get("commit") == ""
sys.exit(0 if ok else 1)
EOF
then
  if [[ -x scripts/guard-ai-text.sh ]]; then pass ".claude/settings.json: attribution off, guard hook wired"
  else fail "scripts/guard-ai-text.sh is not executable"; fi
else
  fail ".claude/settings.json is invalid, or attribution isn't off, or the guard hook isn't wired"
fi

# 4. Shell syntax and exec bits
shells=()
while IFS= read -r f; do shells+=("$f"); done < <(git ls-files -co --exclude-standard -- '*.sh' 'scripts/git-hooks/*' | sort -u)
bad_syntax=(); not_exec=()
for f in "${shells[@]}"; do
  [[ -f "$f" ]] || continue
  bash -n "$f" 2>/dev/null || bad_syntax+=("$f")
  [[ -x "$f" ]] || not_exec+=("$f")
done
[[ ${#bad_syntax[@]} -eq 0 ]] && pass "bash -n on ${#shells[@]} scripts" || fail "syntax errors: ${bad_syntax[*]}"
[[ ${#not_exec[@]} -eq 0 ]] && pass "scripts are executable" || fail "not executable: ${not_exec[*]}"

# 5. Clones stay out of git
if grep -qxE '/?repos/?' .gitignore; then pass ".gitignore covers repos/"; else fail ".gitignore doesn't ignore repos/"; fi
tracked_clones="$(git ls-files -- repos | head -5)"
[[ -z "$tracked_clones" ]] && pass "no tracked files under repos/" || fail "tracked under repos/: $tracked_clones"

# 6-8. Imports, links and path references, privacy
scan_docs() {
  python3 - "$1" <<'EOF'
import os, re, subprocess, sys
own_email = sys.argv[1].strip().lower()
if own_email.endswith(".invalid"):  # test identities used by scripts/tests
    own_email = ""
files = [f for f in subprocess.run(["git", "-c", "core.quotePath=false", "ls-files", "-z", "-co", "--exclude-standard"],
                                  capture_output=True, text=True).stdout.split("\0") if f]
files = [f for f in files if os.path.isfile(f) and not f.startswith("repos/")]
md = [f for f in files if f.endswith(".md")]
out = {"imports": [], "links": [], "refs": [], "privacy": []}

# CLAUDE.md @imports
for line in open("CLAUDE.md", encoding="utf-8"):
    m = re.match(r"@(\S+)\s*$", line.strip())
    if m and not os.path.exists(m.group(1)):
        out["imports"].append(m.group(1))

# Markdown links to local files. build/ is the build's own planning area and may name future files.
link_re = re.compile(r"\]\(([^)\s]+)\)")
ref_re = re.compile(r"`((?:workflows|templates|scripts|adapters|notes|contributions)/[A-Za-z0-9_./-]+\.(?:md|sh|txt|json))`")
for f in md:
    text = open(f, encoding="utf-8", errors="ignore").read()
    text_nocode = re.sub(r"```.*?```", "", text, flags=re.S)
    for target in link_re.findall(text_nocode):
        if re.match(r"[a-z]+:", target) or target.startswith("#"):
            continue
        path = target.split("#", 1)[0]
        if path and not os.path.exists(os.path.normpath(os.path.join(os.path.dirname(f), path))):
            out["links"].append(f"{f} -> {target}")
    if f.startswith("build/"):
        continue
    for ref in ref_re.findall(text_nocode):
        if not os.path.exists(ref):
            out["refs"].append(f"{f} -> {ref}")

# Privacy: personal email providers, the configured git email, token-like strings.
email_re = re.compile(r"[A-Za-z0-9._%+-]+@(gmail|googlemail|yahoo|hotmail|outlook|live|icloud|me|proton|protonmail|pm)\.[a-z.]+", re.I)
token_re = re.compile(r"(ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|gho_[A-Za-z0-9]{20,}|sk-ant-[A-Za-z0-9-]{10,}|sk-[A-Za-z0-9]{32,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----)")
for f in files:
    try:
        text = open(f, encoding="utf-8", errors="ignore").read()
    except OSError:
        continue
    for m in email_re.finditer(text):
        out["privacy"].append(f"{f}: personal email address")
    if own_email and own_email in text.lower():
        out["privacy"].append(f"{f}: contains the configured git user.email")
    if token_re.search(text):
        out["privacy"].append(f"{f}: token-like string")
for k, v in out.items():
    print(k + "\t" + ("|".join(sorted(set(v)))))
EOF
}
py_out="$(scan_docs "$(git config user.email 2>/dev/null || true)")"
get() { printf '%s\n' "$py_out" | awk -F'\t' -v k="$1" '$1==k {print $2}'; }
v="$(get imports)"; [[ -z "$v" ]] && pass "CLAUDE.md imports resolve" || fail "CLAUDE.md imports missing: $v"
v="$(get links)"; [[ -z "$v" ]] && pass "local Markdown links resolve" || fail "broken links: ${v//|/; }"
v="$(get refs)"; [[ -z "$v" ]] && pass "path references to workbench files resolve" || fail "missing referenced files: ${v//|/; }"
v="$(get privacy)"; [[ -z "$v" ]] && pass "privacy scan: no personal emails, git email or tokens in tracked files" || fail "privacy: ${v//|/; }"

# 9. Learning loop: a finished contribution has its lessons recorded (workflows/learn-from-contribution.md)
check_learning() {
  python3 - <<'EOF'
import glob, re
missing = []
for path in sorted(glob.glob("contributions/*/[0-9]*.md")):
    text = open(path, encoding="utf-8").read()
    status = re.search(r"^- Status: \*\*([^*]+)\*\*", text, re.M)
    if not status or not re.match(r"(merged|closed|abandoned|stopped)", status.group(1).strip().lower()):
        continue
    section = re.search(r"^## Learning[^\n]*\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    body = re.sub(r"<!--.*?-->", "", section.group(1), flags=re.S) if section else ""
    real = [l for l in body.splitlines() if l.strip() and not re.search(r"<[^>]+>", l)]
    if not real:
        missing.append(path)
print("|".join(missing))
EOF
}
v="$(check_learning)"
[[ -z "$v" ]] && pass "learning recorded for every finished contribution" \
  || fail "finished contributions without a ## Learning section (run workflows/learn-from-contribution.md): ${v//|/; }"

# 10. Tests
if [[ $run_tests -eq 1 ]]; then
  if out="$(scripts/tests/run-all.sh 2>&1)"; then
    pass "tests: $(printf '%s\n' "$out" | grep -E '^test-' | tr '\n' ' ')"
  else
    fail "tests failed:"; printf '%s\n' "$out" | sed 's/^/      /'
  fi
else
  echo "SKIP  tests (--no-tests)"
fi

echo
if [[ $failures -eq 0 ]]; then echo "validate-workbench: all checks passed"; exit 0; fi
echo "validate-workbench: $failures check(s) failed"; exit 1
