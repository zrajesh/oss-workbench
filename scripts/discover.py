#!/usr/bin/env python3
"""Find contribution opportunities: healthy repos that merge outsiders often and fast, and open
features or bugs that a maintainer has signalled they want, with nobody already on them.

Usage:
  scripts/discover.py [options]                 # search GitHub, print a ranked report
  scripts/discover.py --repos owner/a,owner/b   # skip the repo search, check these repos
  scripts/discover.py --help

Stages (workflows/discover-issues.md explains how to read the output):
  1. Candidate repos: GitHub repo search by language and star band, plus any --repos.
  2. Merge health over --window-days of recently closed PRs: how often the project merges at all
     (merges per week, distinct merge days, days since the last merge) and how outsiders fare
     (distinct outside authors with code PRs, median hours to merge, share of the top author, how
     many outside code PRs were closed unmerged).
  3. Policy: CONTRIBUTING / AGENTS.md / PR templates for "no code contributions", AI rules and
     "issue first". A required AI disclosure passes only when merged outside PRs disclose AI use.
  4. Issues: open, unassigned, created within --issue-days; no linked open PR; no claim in the body,
     the issue form answers or comments; no blocking label (needs-review, needs-triage, ...);
     maintainer approval from labels or comments. Then ranked.

Everything is read-only. It needs `gh` (logged in) and python3. Responses are cached in
--cache-dir: issues for --cache-hours, repo details, merge history and policy files for
--repo-cache-hours, since those change slowly. Expired cache files are deleted on each run.
--watchlist checks only the repos in discover/watchlist.txt; repos and issues in discover/skip.txt
are never reported. Size can't be judged automatically: check the
files a feature would touch before picking it (workflows/evaluate-issue.md).
"""

import argparse
import base64
import concurrent.futures
import datetime as dt
import hashlib
import json
import os
import re
import statistics
import subprocess
import sys
import time

GH_TIMEOUT = 60  # seconds; a stuck gh call otherwise stalls the whole run
BOT_RE = re.compile(r"\[bot\]$|^(dependabot|renovate|github-actions|crowdin-bot|weblate)", re.I)
NON_CODE_TITLE_RE = re.compile(
    r"^\s*(docs?|i18n|l10n|chore|ci|build|translation|translations|deps?)\b[(:!\s]"
    r"|\b(readme|typo|translation|translations|deploy button|bump .* from)\b", re.I)
OUTSIDE = {"CONTRIBUTOR", "FIRST_TIME_CONTRIBUTOR", "FIRST_TIMER", "NONE"}
MAINTAINER = {"OWNER", "MEMBER", "COLLABORATOR"}
BACKEND_RE = re.compile(
    r"backend|server|api\b|apis\b|self-hosted|selfhosted|database|\bsql\b|postgres|mysql|sqlite|redis|queue|"
    r"worker|cli\b|command-line|devops|kubernetes|k8s|docker|monitor|observability|logs?\b|metrics|"
    r"automation|workflow|auth|identity|oauth|cms|headless|webhook|scheduler|cron|proxy|gateway|"
    r"storage|s3|backup|sync|notification|nestjs|express|fastify|graphql|grpc|microservice", re.I)
UI_ONLY_RE = re.compile(
    r"react component|ui (library|kit|components?)|design system|css|charts?\b|chart library|animation|"
    r"3d engine|game engine|icons?\b|browser extension|chrome extension|theme|vscode extension|"
    r"translator|blog", re.I)
EXCLUDE_REPO_RE = re.compile(
    r"awesome|curated list|list of|tutorial|course|interview|roadmap|cheat ?sheet|boilerplate|"
    r"starter|template|example|learn|exercises|homework|book", re.I)

NO_CODE_RE = re.compile(
    r"no longer accept(ing)? (code|pull requests|prs)|not accept(ing)? (code|pull requests|prs)"
    r"|(code|pull request) contributions are (closed|not accepted)", re.I)
AI_FORBIDDEN_RE = re.compile(
    r"(do not|don't|won't|will not|not) (accept|open|submit|merge)[^.\n]{0,60}"
    r"(ai|llm)[- ]generated|no (ai|llm)[- ]generated (code|prs?|pull requests)"
    r"|(ai|llm)[- ](generated|authored) (prs?|pull requests|code) (are|will be) (closed|rejected|not accepted)"
    r"|not to open prs generated with an llm|prs? (that are )?(generated|written) (by|with) (ai|an llm)[^.\n]{0,40}(closed|rejected)",
    re.I)
AI_DISCLOSURE_RE = re.compile(
    r"disclos\w*[^.\n]{0,80}\b(ai|llm|copilot|chatgpt|claude)\b|\b(ai|llm)\b[^.\n]{0,80}disclos"
    r"|have disclosed any use of (llms?|ai)|ai usage policy|use of (ai|llms?)", re.I)
ISSUE_FIRST_RE = re.compile(
    r"open an issue (first|before)|discuss[^.\n]{0,40}(before|first)[^.\n]{0,40}(pr|pull request|work)"
    r"|features? (still )?need an issue first", re.I)
PR_DISCLOSES_AI_RE = re.compile(
    r"\b(ai|llm)[- ]?(assist\w*|generat\w*|tools?|disclos\w*|usage)\b|\b(claude|copilot|chatgpt|cursor|codex)\b"
    r"|used an? (ai|llm)", re.I)

CLAIM_RE = re.compile(
    r"\b(i'?d|i would) (like|love) to (send|open|submit|work on|implement|take|pick|tackle|contribute)"
    r"|\bi(?:'ll| will| can| could) (send|open|submit|work on|implement|take|pick up|tackle)\b[^.\n]{0,30}"
    r"(pr|pull request|this|it|fix|feature|that)"
    r"|\b(working on (this|it|a fix|a pr))\b|\bi'?m (on it|working on)\b|\bassign (it |this )?(to )?me\b"
    r"|\bcan i (work on|take|pick)\b|\bi have (a|an open) (pr|fix|branch)\b|\bhappy to (send|open|submit) (a |the )?(pr|pull request)"
    r"|\bi(?:'ll| will) (send|open|submit) (a |the )?(pr|pull request)",
    re.I)
FORM_IMPLEMENT_RE = re.compile(
    r"would you like to (implement|work on) this\??\s*\n+\s*(yes|maybe)", re.I)
FORM_BLOCK_RE = re.compile(r"nobody should open a pull request[^.\n]{0,80}(needs-review|label)", re.I)
APPROVE_RE = re.compile(
    r"\bprs? (are |is )?welcome\b|pull requests? (are |is )?welcome|\bwould (accept|merge|welcome|review)\b"
    r"|happy to (accept|review|merge|take)|\bgo ahead\b|\bfeel free to\b|contributions? (are )?welcome"
    r"|\b(open|send|submit) a pr\b|\bsounds good\b|\bmakes sense\b|\bgood idea\b|let'?s (do|add|support) (it|this)"
    r"|\bwe'?d (accept|take|like)\b|\bopen to (a |this |that )?(pr|contribution|change)", re.I)
REJECT_RE = re.compile(
    r"\bwon'?t (fix|do|add|implement|support)\b|\bnot planned\b|\bout of scope\b|\bnot interested\b"
    r"|\bno plans? to\b|\bdon'?t (want|plan) to (add|support)\b|\bwe'?re not going to\b|\bdecline", re.I)
DOUBT_RE = re.compile(
    r"is this really|not (sure|convinced)|i don'?t think (we|this|that|it)|i'?m (hesitant|skeptical)"
    r"|not a (good )?fit|rather not|prefer not", re.I)
APPROVE_LABEL_RE = re.compile(
    r"accepted|approved|help.?wanted|pr.?welcome|up.?for.?grabs|good.?first|contributions.?welcome|ready", re.I)
BLOCK_LABEL_RE = re.compile(
    r"needs.?review|needs.?triage|triage.?needed|question|support|wont.?fix|won't fix|duplicate|invalid|"
    r"stale|blocked|waiting|needs.?info|needs.?design|discussion|not.?planned|on.?hold|declined|"
    r"needs.?(maintainer.?)?decision|needs.?(approval|discussion|feedback)|awaiting", re.I)
SKILL_TAGS = {
    "config": r"\benv(ironment)? var|\bconfig(uration)?\b|\bflag\b|\bsetting|\.ya?ml\b|\boption\b",
    "api": r"\bapi\b|endpoint|\brest\b|graphql|grpc|\brpc\b|webhook|request|response|openapi",
    "data": r"\bsql\b|query|queries|database|\bdb\b|postgres|mysql|sqlite|clickhouse|aggregat|index|percentile|export|import",
    "migration": r"migration|schema|column|\btable\b|backfill",
    "auth": r"\bauth|oauth|oidc|\bsso\b|token|permission|\brole|rbac|login|session",
    "async": r"\bqueue|\bjob\b|\bjobs\b|worker|cron|schedul|background|async|event bus|pub/?sub",
    "reliability": r"retry|retries|timeout|idempoten|graceful|shutdown|rate.?limit|backoff|failover|resilien",
    "performance": r"performance|\bslow\b|latency|\bcache|caching|memory|\bcpu\b|optimi[sz]",
    "observability": r"metric|prometheus|tracing|\btrace|opentelemetry|\blogs?\b|logging|monitor",
    "design": r"proposal|\brfc\b|design doc|architecture|refactor|plugin system",
}
SKILL_RES = {k: re.compile(v, re.I) for k, v in SKILL_TAGS.items()}


def tag_skills(text):
    """Roadmap skills (growth/ROADMAP.md) an issue's text suggests."""
    return [k for k, rx in SKILL_RES.items() if rx.search(text or "")]


FEATURE_RE = re.compile(r"feat|feature|enhancement|proposal|improvement|request|idea", re.I)
BUG_RE = re.compile(r"bug|regression|defect|broken", re.I)


# ---------------------------------------------------------------- GitHub access with a cache

class GitHub:
    def __init__(self, cache_dir, cache_hours, verbose=False, repo_cache_hours=None):
        self.cache_dir = cache_dir
        self.ttl = cache_hours * 3600
        self.repo_ttl = (repo_cache_hours if repo_cache_hours is not None else cache_hours) * 3600
        self.verbose = verbose
        self.calls = 0
        if cache_dir:
            os.makedirs(cache_dir, exist_ok=True)

    def prune(self, now=None):
        """Delete cache files older than the longest TTL; they can never be read again."""
        if not self.cache_dir:
            return 0
        now = now or time.time()
        removed = 0
        for entry in os.scandir(self.cache_dir):
            try:
                if entry.name.endswith(".json") and now - entry.stat().st_mtime >= max(self.ttl, self.repo_ttl):
                    os.remove(entry.path)
                    removed += 1
            except FileNotFoundError:
                pass  # another run pruned it first
        return removed

    def get(self, path, params=None, search=False, slow=False):
        params = params or {}
        key = hashlib.sha256(json.dumps([path, sorted(params.items())]).encode()).hexdigest()
        cache_file = os.path.join(self.cache_dir, key + ".json") if self.cache_dir else None
        ttl = self.repo_ttl if slow else self.ttl
        if cache_file and os.path.exists(cache_file) and time.time() - os.path.getmtime(cache_file) < ttl:
            with open(cache_file, encoding="utf-8") as fh:
                return json.load(fh)
        args = ["gh", "api", "-X", "GET", path, "-H", "Accept: application/vnd.github+json"]
        for k, v in params.items():
            args += ["-f", f"{k}={v}"]
        for attempt in range(3):
            if search:
                time.sleep(2.2)  # search API: 30 requests a minute
            self.calls += 1
            try:
                res = subprocess.run(args, capture_output=True, text=True, timeout=GH_TIMEOUT)
            except subprocess.TimeoutExpired:
                self.log(f"gh api {path} timed out after {GH_TIMEOUT}s")
                continue
            if res.returncode == 0:
                data = json.loads(res.stdout or "null")
                if cache_file:
                    with open(cache_file, "w", encoding="utf-8") as fh:
                        json.dump(data, fh)
                return data
            err = res.stderr.strip()
            if "rate limit" in err.lower():
                wait = 30 * (attempt + 1)
                self.log(f"rate limited on {path}, waiting {wait}s")
                time.sleep(wait)
                continue
            if "404" in err or "Not Found" in err:
                if cache_file:
                    with open(cache_file, "w", encoding="utf-8") as fh:
                        json.dump(None, fh)
                return None
            self.log(f"gh api {path} failed: {err[:200]}")
            time.sleep(2)
        return None

    def log(self, msg):
        if self.verbose:
            print(f"[discover] {msg}", file=sys.stderr)


def parse_time(s):
    return dt.datetime.fromisoformat(s.replace("Z", "+00:00")) if s else None


# ---------------------------------------------------------------- stage 1: candidate repos

def is_backend(text):
    return bool(BACKEND_RE.search(text)) and not UI_ONLY_RE.search(text)


def search_repos(gh, langs, min_stars, max_stars, pushed_days, topics, backend=False):
    since = (dt.date.today() - dt.timedelta(days=pushed_days)).isoformat()
    edges = [min_stars]
    for e in (3000, 8000, 20000):
        if min_stars < e < max_stars:
            edges.append(e)
    edges.append(max_stars)
    found = {}
    for lang in langs:
        for lo, hi in zip(edges, edges[1:]):
            for sort in ("help-wanted-issues", "updated"):
                q = f"language:{lang} stars:{lo}..{hi} pushed:>={since} archived:false fork:false"
                if topics:
                    q += " " + " ".join(f"topic:{t}" for t in topics)
                data = gh.get("search/repositories", {"q": q, "sort": sort, "per_page": 100}, search=True) or {}
                for r in data.get("items", []):
                    text = f"{r.get('full_name','')} {r.get('description') or ''} {' '.join(r.get('topics') or [])}"
                    if r.get("is_template") or EXCLUDE_REPO_RE.search(text):
                        continue
                    if backend and not is_backend(text):
                        continue
                    found[r["full_name"]] = {"stars": r["stargazers_count"], "language": r.get("language") or lang,
                                             "description": (r.get("description") or "")[:100]}
    return found


# ---------------------------------------------------------------- stage 2: merge health

def merge_health(prs, window_days, now=None):
    """Merge frequency of the project and how outside code contributions fare. Pure: takes the
    closed-PR list as returned by the REST API."""
    now = now or dt.datetime.now(dt.timezone.utc)
    start = now - dt.timedelta(days=window_days)
    merged_any, merge_days, last_merge = 0, set(), None
    out_hours, out_authors, out_closed = [], [], 0
    ai_disclosed = 0
    for pr in prs or []:
        login = (pr.get("user") or {}).get("login") or ""
        if BOT_RE.search(login) or (pr.get("user") or {}).get("type") == "Bot":
            continue
        merged = parse_time(pr.get("merged_at"))
        closed = parse_time(pr.get("closed_at"))
        if merged and merged >= start:
            merged_any += 1
            merge_days.add(merged.date())
            last_merge = max(last_merge, merged) if last_merge else merged
        outside_code = pr.get("author_association") in OUTSIDE and not NON_CODE_TITLE_RE.search(pr.get("title") or "")
        if not outside_code:
            continue
        if merged and merged >= start:
            created = parse_time(pr.get("created_at"))
            out_hours.append((merged - created).total_seconds() / 3600)
            out_authors.append(login)
            if PR_DISCLOSES_AI_RE.search(pr.get("body") or ""):
                ai_disclosed += 1
        elif not merged and closed and closed >= start:
            out_closed += 1
    counts = {}
    for a in out_authors:
        counts[a] = counts.get(a, 0) + 1
    n = len(out_authors)
    return {
        "merges_per_week": round(merged_any / (window_days / 7), 1),
        "merge_days": len(merge_days),
        "days_since_last_merge": (now - last_merge).days if last_merge else None,
        "outside_merged": n,
        "outside_authors": len(counts),
        "top_author_share": round(100 * max(counts.values()) / n) if n else 0,
        "median_hours": round(statistics.median(out_hours)) if out_hours else None,
        "outside_closed_unmerged": out_closed,
        "ai_disclosed_merged": ai_disclosed,
    }


def health_ok(h, a):
    reasons = []
    if h["outside_authors"] < a.min_authors:
        reasons.append(f"{h['outside_authors']} outside authors < {a.min_authors}")
    if h["median_hours"] is None or h["median_hours"] > a.max_median_hours:
        reasons.append(f"median merge {h['median_hours']}h > {a.max_median_hours}h")
    if h["top_author_share"] > a.max_top_share:
        reasons.append(f"top author {h['top_author_share']}% > {a.max_top_share}%")
    if h["merges_per_week"] < a.min_merges_week:
        reasons.append(f"{h['merges_per_week']} merges/week < {a.min_merges_week}")
    if h["days_since_last_merge"] is None or h["days_since_last_merge"] > a.max_days_since_merge:
        reasons.append(f"last merge {h['days_since_last_merge']} days ago")
    merged, rejected = h["outside_merged"], h["outside_closed_unmerged"]
    if merged + rejected >= 5 and rejected > merged:
        reasons.append(f"more outside code PRs closed unmerged ({rejected}) than merged ({merged})")
    return reasons


# ---------------------------------------------------------------- stage 3: policy

POLICY_FILES = ["CONTRIBUTING.md", ".github/CONTRIBUTING.md", "docs/CONTRIBUTING.md", "AGENTS.md",
                ".github/pull_request_template.md", ".github/PULL_REQUEST_TEMPLATE.md"]


def classify_policy(text, ai_disclosed_merged):
    """Returns (verdict, notes). verdict: ok, disclosure-ok, skip."""
    notes = []
    if NO_CODE_RE.search(text):
        return "skip", ["does not accept code contributions"]
    if AI_FORBIDDEN_RE.search(text):
        return "skip", ["forbids AI-generated PRs"]
    if ISSUE_FIRST_RE.search(text):
        notes.append("wants an issue or discussion first")
    if AI_DISCLOSURE_RE.search(text):
        if ai_disclosed_merged > 0:
            return "disclosure-ok", notes + [f"AI disclosure required; {ai_disclosed_merged} disclosed outside PRs merged"]
        return "skip", notes + ["AI disclosure required, no merged disclosed PRs seen"]
    return "ok", notes


def fetch_policy_text(gh, repo):
    parts = []
    for f in POLICY_FILES:
        data = gh.get(f"repos/{repo}/contents/{f}", slow=True)
        if isinstance(data, dict) and data.get("content"):
            try:
                parts.append(base64.b64decode(data["content"]).decode("utf-8", "replace"))
            except Exception:
                pass
    return "\n".join(parts)


# ---------------------------------------------------------------- stage 4: issues

def plain(text):
    """Curly quotes to straight ones, so "I’ll" matches like "I'll"."""
    return (text or "").replace("\u2019", "'").replace("\u2018", "'").replace("\u201c", '"').replace("\u201d", '"')


def evaluate_issue(issue, comments, xref_open_prs, xref_closed_prs, now=None, claim_days=14):
    """Pure: decides whether an issue is free and wanted. Returns (keep, info)."""
    now = now or dt.datetime.now(dt.timezone.utc)
    labels = [l["name"] for l in issue.get("labels", [])]
    body = plain(issue.get("body"))
    created = parse_time(issue["created_at"])
    info = {"labels": labels, "approval": [], "notes": [], "reactions": (issue.get("reactions") or {}).get("+1", 0)}

    blocking = [l for l in labels if BLOCK_LABEL_RE.search(l)]
    if blocking:
        return False, dict(info, reason=f"blocking label: {', '.join(blocking)}")
    if FORM_BLOCK_RE.search(body) and any(re.search(r"review|triage", l, re.I) for l in labels):
        return False, dict(info, reason="issue form forbids PRs while it's under review")
    if xref_open_prs:
        return False, dict(info, reason=f"open PR: {', '.join(xref_open_prs)}")

    claimed_at = None
    if CLAIM_RE.search(body) or FORM_IMPLEMENT_RE.search(body):
        claimed_at = created
        info["notes"].append("reporter wants to implement it")
    for c in comments:
        assoc = c.get("author_association")
        text = plain(c.get("body"))
        when = parse_time(c["created_at"])
        if assoc in MAINTAINER:
            if REJECT_RE.search(text):
                return False, dict(info, reason="maintainer declined: " + snippet(text, REJECT_RE))
            if APPROVE_RE.search(text) and not DOUBT_RE.search(text):
                info["approval"].append(f"{c['user']['login']}: \"{snippet(text, APPROVE_RE)}\"")
        elif CLAIM_RE.search(text):
            claimed_at = max(claimed_at, when) if claimed_at else when
    if claimed_at and (now - claimed_at).days < claim_days:
        return False, dict(info, reason=f"claimed {(now - claimed_at).days} days ago")
    if claimed_at:
        info["notes"].append(f"stale claim from {claimed_at.date()} (ask before taking over)")
    if xref_closed_prs:
        info["notes"].append(f"earlier attempt closed: {', '.join(xref_closed_prs)}")
    approved_labels = [l for l in labels if APPROVE_LABEL_RE.search(l)]
    if approved_labels:
        info["approval"].insert(0, "label: " + ", ".join(approved_labels))
    return True, info


def snippet(text, rx, width=70):
    m = rx.search(text)
    if not m:
        return text[:width]
    start = max(0, m.start() - width // 2)
    return re.sub(r"\s+", " ", text[start:start + width]).strip()


def score_issue(info, health, age_days):
    s = 0
    s += 40 if any(a.startswith("label:") for a in info["approval"]) else 0
    s += 35 if any(not a.startswith("label:") for a in info["approval"]) else 0
    s += min(info["reactions"], 10) * 2
    s += 10 if 7 <= age_days <= 180 else 0
    med = health.get("median_hours") or 999
    s += 15 if med <= 24 else 8 if med <= 72 else 0
    s += min(health.get("merges_per_week", 0), 10)
    s -= 15 if any("stale claim" in n for n in info["notes"]) else 0
    s -= 10 if any("earlier attempt" in n for n in info["notes"]) else 0
    return round(s)


def scan_issues(gh, repo, health, a, now):
    since = now - dt.timedelta(days=a.issue_days)
    results = []
    for page in (1, 2, 3):
        issues = gh.get(f"repos/{repo}/issues", {"state": "open", "sort": "created", "direction": "desc",
                                                   "per_page": 100, "page": page}) or []
        if not issues:
            break
        for it in issues:
            if it.get("pull_request") or it.get("assignees"):
                continue
            created = parse_time(it["created_at"])
            if created < since:
                break
            labels = " ".join(l["name"] for l in it.get("labels", []))
            kind_text = labels + " " + it.get("title", "")
            if a.kind == "feature" and (BUG_RE.search(labels) or not FEATURE_RE.search(kind_text)):
                continue
            if a.kind == "bug" and not BUG_RE.search(kind_text):
                continue
            comments = gh.get(f"repos/{repo}/issues/{it['number']}/comments", {"per_page": 100}) if it.get("comments") else []
            timeline = gh.get(f"repos/{repo}/issues/{it['number']}/timeline", {"per_page": 100}) or []
            open_prs, closed_prs = [], []
            for ev in timeline:
                src = (ev.get("source") or {}).get("issue") or {}
                if ev.get("event") == "cross-referenced" and src.get("pull_request"):
                    (open_prs if src.get("state") == "open" else closed_prs).append(f"#{src.get('number')}")
            keep, info = evaluate_issue(it, comments or [], open_prs, closed_prs, now, a.claim_days)
            if not keep:
                continue
            if a.require_approval and not info["approval"]:
                continue
            skills = tag_skills(f"{it.get('title', '')} {it.get('body') or ''} {labels}")
            if a.skill and not set(a.skill) & set(skills):
                continue
            info["skills"] = skills
            age = (now - created).days
            results.append({"repo": repo, "number": it["number"], "title": it["title"], "url": it["html_url"],
                            "age_days": age, "comments": it.get("comments", 0), "score": score_issue(info, health, age),
                            **info})
        else:
            continue
        break
    return results


# ---------------------------------------------------------------- report

def render(report, a):
    lines = [f"# Discovery {dt.date.today().isoformat()}", "",
             f"Languages: {', '.join(a.lang)}. Stars {a.min_stars}..{a.max_stars}. Health window {a.window_days} days. "
             f"Issues from the last {a.issue_days} days, kind: {a.kind}"
             f"{', maintainer approval required' if a.require_approval else ''}.", "",
             f"Repos searched: {report['searched']}, healthy: {len(report['healthy'])}, policy ok: {len(report['eligible'])}. "
             f"GitHub calls: {report['calls']}.", "", "## Healthy repos (merge frequency and outsider merges)", "",
             "| Repo | Stars | Merges/week | Merge days | Last merge | Outside authors | Median merge | Top author | Closed unmerged | Policy |",
             "|---|---:|---:|---:|---:|---:|---:|---:|---:|---|"]
    for repo, r in sorted(report["healthy"].items(), key=lambda kv: (kv[1]["health"]["median_hours"] or 999)):
        h = r["health"]
        pol = r.get("policy", "-") + (f" ({'; '.join(r.get('policy_notes', []))})" if r.get("policy_notes") else "")
        lines.append(f"| [{repo}](https://github.com/{repo}) | {r['stars']} | {h['merges_per_week']} | {h['merge_days']} | "
                     f"{h['days_since_last_merge']}d | {h['outside_authors']} | {h['median_hours']}h | "
                     f"{h['top_author_share']}% | {h['outside_closed_unmerged']} | {pol} |")
    lines += ["", f"## Top {a.top} opportunities", ""]
    if not report["issues"]:
        lines.append("None matched. Loosen --issue-days, --kind or --require-approval, or widen the repo search.")
    for i, it in enumerate(sorted(report["issues"], key=lambda x: -x["score"])[:a.top], 1):
        lines += [f"{i}. **[{it['repo']}#{it['number']}]({it['url']})** {it['title']} (score {it['score']})",
                  f"   - {it['age_days']} days old, {it['comments']} comments, +{it['reactions']}, labels: {', '.join(it['labels']) or 'none'}",
                  f"   - Maintainer signal: {'; '.join(it['approval']) or 'none yet'}",
                  f"   - Skills: {' '.join('[' + s + ']' for s in it.get('skills', [])) or '-'}"]
        if it["notes"]:
            lines.append(f"   - Notes: {'; '.join(it['notes'])}")
    if report.get("dropped") and len(report["dropped"]) <= a.show_dropped:
        lines += ["", "## Dropped repos", ""] + [f"- {n}: {why}" for n, why in sorted(report["dropped"].items())]
    elif report.get("dropped"):
        lines += ["", f"## Dropped repos", "", f"{len(report['dropped'])} repos dropped; see --json for the reasons."]
    lines += ["", "Next: for each pick, estimate size from the files it would touch and run the competition check "
              "in workflows/evaluate-issue.md before claiming or coding."]
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------- repo lists

WORKBENCH = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WATCHLIST = os.path.join(WORKBENCH, "discover", "watchlist.txt")
SKIPLIST = os.path.join(WORKBENCH, "discover", "skip.txt")


def read_list(path):
    """Entries of a list file, one per line, a '#' at the start or after a space starting a comment:
    {entry: reason}. A '#' inside an entry (owner/repo#12) is part of it."""
    entries = {}
    if not path or not os.path.isfile(path):
        return entries
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            match = re.search(r"(^|\s)#", line)
            entry, reason = (line[:match.start()], line[match.end():]) if match else (line, "")
            entry = entry.strip()
            if entry:
                entries[entry.lower()] = reason.strip()
    return entries


def skipped_issue(skip, repo, number):
    """The skip reason for the issue or its repo, or None."""
    reason = skip.get(f"{repo}#{number}".lower())
    return reason if reason is not None else skip.get(repo.lower())


# ---------------------------------------------------------------- main

def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--lang", default="go,typescript,javascript", type=lambda s: s.split(","))
    p.add_argument("--min-stars", type=int, default=1000)
    p.add_argument("--max-stars", type=int, default=30000)
    p.add_argument("--pushed-days", type=int, default=7)
    p.add_argument("--backend", action="store_true",
                   help="keep backend, server, CLI and infra projects; skip UI-only libraries and extensions")
    p.add_argument("--topic", action="append", default=[], help="repo topic to require, repeatable (e.g. self-hosted)")
    p.add_argument("--repos", default="", help="comma-separated owner/repo list or a file with one per line")
    p.add_argument("--watchlist", action="store_true",
                   help="check only the repos in discover/watchlist.txt (fast; use for routine searches)")
    p.add_argument("--skip", default=SKIPLIST,
                   help="file of owner/repo or owner/repo#N never to report, with '# reason' (default discover/skip.txt)")
    p.add_argument("--max-repos", type=int, default=400)
    p.add_argument("--window-days", type=int, default=60)
    p.add_argument("--min-authors", type=int, default=8)
    p.add_argument("--max-median-hours", type=int, default=72)
    p.add_argument("--max-top-share", type=int, default=40)
    p.add_argument("--min-merges-week", type=float, default=3)
    p.add_argument("--max-days-since-merge", type=int, default=7)
    p.add_argument("--issue-days", type=int, default=180)
    p.add_argument("--kind", choices=["feature", "bug", "any"], default="feature")
    p.add_argument("--skill", action="append", default=[], choices=sorted(SKILL_TAGS),
                   help="only issues tagged with this roadmap skill (growth/ROADMAP.md), repeatable")
    p.add_argument("--require-approval", action="store_true", help="only issues with a maintainer label or comment saying yes")
    p.add_argument("--claim-days", type=int, default=14)
    p.add_argument("--top", type=int, default=15)
    p.add_argument("--show-dropped", type=int, default=40, help="list dropped repos with reasons when there are at most this many")
    p.add_argument("--out", help="write the Markdown report here (e.g. notes/discovery-YYYY-MM-DD.md)")
    p.add_argument("--json", help="write the raw results as JSON here")
    p.add_argument("--cache-dir", default=os.path.expanduser("~/.cache/oss-workbench/discover"))
    p.add_argument("--cache-hours", type=float, default=12, help="how long issue data is cached")
    p.add_argument("--repo-cache-hours", type=float, default=168,
                   help="how long repo details, merge history and policy files are cached")
    p.add_argument("--workers", type=int, default=8)
    p.add_argument("-v", "--verbose", action="store_true")
    a = p.parse_args(argv)

    gh = GitHub(a.cache_dir, a.cache_hours, a.verbose, a.repo_cache_hours)
    gh.log(f"cache: removed {gh.prune()} expired files")
    now = dt.datetime.now(dt.timezone.utc)
    skip = read_list(a.skip)
    if a.watchlist:
        a.repos = WATCHLIST

    repos = {}
    if a.repos:
        names = list(read_list(a.repos)) if os.path.isfile(a.repos) else a.repos.split(",")
        for n in filter(None, (x.strip() for x in names)):
            info = gh.get(f"repos/{n}", slow=True) or {}
            repos[n] = {"stars": info.get("stargazers_count", 0), "language": info.get("language") or "",
                        "description": (info.get("description") or "")[:100]}
    else:
        gh.log("stage 1: searching repos")
        repos = search_repos(gh, a.lang, a.min_stars, a.max_stars, a.pushed_days, a.topic, a.backend)
    skipped = {n: skip[n.lower()] for n in repos if n.lower() in skip}
    names = sorted((n for n in repos if n not in skipped), key=lambda n: -repos[n]["stars"])[:a.max_repos]
    gh.log(f"stage 2: merge health for {len(names)} repos")

    def health_for(n):
        prs = []
        for page in (1, 2):
            batch = gh.get(f"repos/{n}/pulls", {"state": "closed", "sort": "updated", "direction": "desc",
                                               "per_page": 100, "page": page}, slow=True) or []
            prs += batch
            if len(batch) < 100:
                break
        return n, merge_health(prs, a.window_days, now)

    healthy, dropped = {}, {n: "skip list: " + (r or "listed") for n, r in skipped.items()}
    with concurrent.futures.ThreadPoolExecutor(a.workers) as ex:
        for n, h in ex.map(health_for, names):
            reasons = health_ok(h, a)
            if reasons:
                dropped[n] = "; ".join(reasons)
            else:
                healthy[n] = dict(repos[n], health=h)

    gh.log(f"stage 3: policy for {len(healthy)} healthy repos")
    eligible = {}
    for n, r in healthy.items():
        verdict, notes = classify_policy(fetch_policy_text(gh, n), r["health"]["ai_disclosed_merged"])
        r["policy"], r["policy_notes"] = verdict, notes
        if verdict != "skip":
            eligible[n] = r
        else:
            dropped[n] = "policy: " + "; ".join(notes)

    gh.log(f"stage 4: issues in {len(eligible)} repos")
    issues = []
    with concurrent.futures.ThreadPoolExecutor(max(1, a.workers // 2)) as ex:
        for res in ex.map(lambda n: scan_issues(gh, n, eligible[n]["health"], a, now), eligible):
            issues += [i for i in res if skipped_issue(skip, i["repo"], i["number"]) is None]

    report = {"searched": len(names), "healthy": healthy, "eligible": eligible, "dropped": dropped, "issues": issues,
              "calls": gh.calls}
    text = render(report, a)
    if a.out:
        with open(a.out, "w", encoding="utf-8") as fh:
            fh.write(text)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as fh:
            json.dump(report, fh, indent=1, default=str)
    sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
