"""Offline tests for scripts/discover.py: the decision logic, with fixed fixtures and no network."""

import argparse
import datetime as dt
import importlib.util
import hashlib
import json
import os
import shutil
import tempfile
import time
import unittest
from unittest import mock

here = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("discover", os.path.join(here, "..", "discover.py"))
d = importlib.util.module_from_spec(spec)
spec.loader.exec_module(d)

NOW = dt.datetime(2026, 12, 12, tzinfo=dt.timezone.utc)


def ago(days, hours=0):
    return (NOW - dt.timedelta(days=days, hours=hours)).isoformat().replace("+00:00", "Z")


def pr(login, assoc="CONTRIBUTOR", title="fix(hub): handle x", created=10, merged=9, closed=None, body="", bot=False):
    return {"user": {"login": login, "type": "Bot" if bot else "User"}, "author_association": assoc, "title": title,
            "created_at": ago(created), "merged_at": ago(merged) if merged is not None else None,
            "closed_at": ago(closed if closed is not None else (merged if merged is not None else created)), "body": body}


def args(**kw):
    base = dict(min_authors=3, max_median_hours=72, max_top_share=40, min_merges_week=1, max_days_since_merge=7)
    base.update(kw)
    return argparse.Namespace(**base)


def issue(body="", labels=(), created=30, reactions=0):
    return {"body": body, "labels": [{"name": l} for l in labels], "created_at": ago(created),
            "reactions": {"+1": reactions}}


def comment(text, assoc="NONE", days=5, login="someone"):
    return {"body": text, "author_association": assoc, "created_at": ago(days), "user": {"login": login}}


class MergeHealth(unittest.TestCase):
    def test_counts_outsiders_frequency_and_speed(self):
        prs = [pr("a", created=10, merged=9), pr("b", created=6, merged=5), pr("c", created=3, merged=2, body="I used an AI assistant"),
               pr("maint", assoc="OWNER", created=2, merged=1),
               pr("d", title="docs: fix readme", created=4, merged=3),
               pr("dependabot[bot]", bot=True, created=1, merged=0),
               pr("e", created=8, merged=None, closed=7),
               pr("old", created=200, merged=199)]
        h = d.merge_health(prs, 60, NOW)
        self.assertEqual(h["outside_merged"], 3)          # docs, owner, bot and old ones excluded
        self.assertEqual(h["outside_authors"], 3)
        self.assertEqual(h["median_hours"], 24)
        self.assertEqual(h["outside_closed_unmerged"], 1)
        self.assertEqual(h["ai_disclosed_merged"], 1)
        self.assertEqual(h["days_since_last_merge"], 1)   # the owner's merge counts for frequency
        self.assertEqual(h["merge_days"], 5)              # a, b, c, owner, docs (bot excluded)
        self.assertEqual(h["merges_per_week"], 0.6)

    def test_health_gates(self):
        good = {"outside_authors": 5, "median_hours": 20, "top_author_share": 30, "merges_per_week": 4,
                "days_since_last_merge": 1, "outside_merged": 5, "outside_closed_unmerged": 1}
        self.assertEqual(d.health_ok(good, args()), [])
        self.assertTrue(d.health_ok(dict(good, median_hours=300), args()))
        self.assertTrue(d.health_ok(dict(good, top_author_share=90), args()))
        self.assertTrue(d.health_ok(dict(good, days_since_last_merge=40), args()))
        self.assertTrue(d.health_ok(dict(good, outside_merged=2, outside_closed_unmerged=6), args()))


class Policy(unittest.TestCase):
    def test_no_code(self):
        self.assertEqual(d.classify_policy("**November 2026**: I no longer accept code contributions.", 0)[0], "skip")

    def test_ai_forbidden(self):
        self.assertEqual(d.classify_policy("We ask you not to open PRs generated with an LLM.", 5)[0], "skip")

    def test_disclosure_needs_evidence(self):
        text = "If an AI wrote a meaningful part of your change, disclose AI use in the PR description."
        self.assertEqual(d.classify_policy(text, 0)[0], "skip")
        self.assertEqual(d.classify_policy(text, 3)[0], "disclosure-ok")

    def test_plain_and_issue_first(self):
        self.assertEqual(d.classify_policy("Run make test before sending a PR.", 0), ("ok", []))
        verdict, notes = d.classify_policy("Please open an issue first for features.", 0)
        self.assertEqual(verdict, "ok")
        self.assertIn("issue", notes[0])


class Issues(unittest.TestCase):
    def ev(self, it, comments=(), open_prs=(), closed_prs=()):
        return d.evaluate_issue(it, list(comments), list(open_prs), list(closed_prs), NOW, 14)

    def test_free_and_approved(self):
        keep, info = self.ev(issue("Add an option", labels=["enhancement"]),
                             [comment("Sounds good, PRs welcome!", assoc="MEMBER", login="maint")])
        self.assertTrue(keep)
        self.assertIn("maint", info["approval"][0])

    def test_claim_in_body_is_recent(self):
        keep, info = self.ev(issue("Feature. I'd like to send the PR myself.", created=4))
        self.assertFalse(keep)
        self.assertIn("claimed", info["reason"])

    def test_claim_in_form_answer(self):
        body = "### Would you like to implement this?\n\nYes\n"
        self.assertFalse(self.ev(issue(body, created=3))[0])

    def test_old_claim_is_kept_with_a_note(self):
        keep, info = self.ev(issue("I'd like to work on this", created=90))
        self.assertTrue(keep)
        self.assertTrue(any("stale claim" in n for n in info["notes"]))

    def test_recent_comment_claim(self):
        self.assertFalse(self.ev(issue("x"), [comment("I'll open a PR for this", days=2)])[0])

    def test_blocking_label_and_form_rule(self):
        self.assertFalse(self.ev(issue("x", labels=["enhancement", "needs-review"]))[0])

    def test_open_pr(self):
        keep, info = self.ev(issue("x"), open_prs=["#42"])
        self.assertFalse(keep)
        self.assertIn("#42", info["reason"])

    def test_maintainer_declined(self):
        self.assertFalse(self.ev(issue("x"), [comment("This is out of scope for us.", assoc="OWNER")])[0])

    def test_closed_attempt_noted(self):
        keep, info = self.ev(issue("x"), closed_prs=["#7"])
        self.assertTrue(keep)
        self.assertIn("#7", info["notes"][0])

    def test_score_prefers_approval_and_fast_repos(self):
        approved = {"approval": ["label: help wanted", "m: \"PRs welcome\""], "notes": [], "reactions": 2}
        plain = {"approval": [], "notes": [], "reactions": 2}
        fast, slow = {"median_hours": 10, "merges_per_week": 8}, {"median_hours": 300, "merges_per_week": 1}
        self.assertGreater(d.score_issue(approved, fast, 30), d.score_issue(plain, fast, 30))
        self.assertGreater(d.score_issue(plain, fast, 30), d.score_issue(plain, slow, 30))

    def test_doubt_is_not_approval(self):
        keep, info = self.ev(issue("x"), [comment("Is this really a good idea? I don't think we need it.", assoc="MEMBER")])
        self.assertEqual(info["approval"], [])

    def test_maintainer_decision_label_blocks(self):
        self.assertFalse(self.ev(issue("x", labels=["enhancement", "needs:maintainer-decision"]))[0])

    def test_curly_apostrophe_claim(self):
        c = comment("Once that plugin is finished, I\u2019ll submit a PR for this issue.", days=3)
        self.assertFalse(self.ev(issue("x"), [c])[0])

    def test_skill_tags(self):
        self.assertEqual(d.tag_skills("Add percentile (p95/p99) aggregation type to the ClickHouse query"), ["data"])
        tags = d.tag_skills("Retry webhook delivery with backoff from a background worker")
        for tag in ("api", "async", "reliability"):
            self.assertIn(tag, tags)
        self.assertIn("auth", d.tag_skills("Set the universal token from an environment variable"))
        self.assertIn("config", d.tag_skills("Set the universal token from an environment variable"))

    def test_backend_filter(self):
        self.assertTrue(d.is_backend("woodpecker-ci/woodpecker Simple yet powerful CI/CD engine docker kubernetes"))
        self.assertTrue(d.is_backend("nestjs api server with postgres"))
        self.assertFalse(d.is_backend("recharts/recharts Redefined chart library built with React and D3"))
        self.assertFalse(d.is_backend("fishjar/kiss-translator browser extension translator"))


class ListsAndCache(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.dir)

    def write(self, name, text):
        path = os.path.join(self.dir, name)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)
        return path

    def test_read_list_strips_comments_and_case(self):
        path = self.write("l.txt", "# header\n\nOwner/Repo   # needs disclosure\nother/repo#12\n")
        self.assertEqual(d.read_list(path), {"owner/repo": "needs disclosure", "other/repo#12": ""})
        self.assertEqual(d.read_list(os.path.join(self.dir, "missing.txt")), {})

    def test_skipped_issue(self):
        skip = {"owner/repo": "disclosure", "other/repo#12": "taken"}
        self.assertEqual(d.skipped_issue(skip, "Owner/Repo", 5), "disclosure")
        self.assertEqual(d.skipped_issue(skip, "other/repo", 12), "taken")
        self.assertIsNone(d.skipped_issue(skip, "other/repo", 13))

    def test_repo_data_cached_longer_than_issues(self):
        gh = d.GitHub(self.dir, cache_hours=12, repo_cache_hours=168)
        for path in ("repos/a/b", "repos/a/b/issues"):
            key = hashlib.sha256(json.dumps([path, []]).encode()).hexdigest()
            cached = self.write(key + ".json", json.dumps({"path": path}))
            day_old = time.time() - 24 * 3600
            os.utime(cached, (day_old, day_old))
        self.assertEqual(gh.get("repos/a/b", slow=True), {"path": "repos/a/b"})
        self.assertEqual(gh.calls, 0)
        with mock.patch.object(d.subprocess, "run", return_value=mock.Mock(returncode=0, stdout="[]", stderr="")):
            self.assertEqual(gh.get("repos/a/b/issues"), [])
        self.assertEqual(gh.calls, 1)

    def test_not_found_is_cached(self):
        gh = d.GitHub(self.dir, cache_hours=12, repo_cache_hours=168)
        missing = mock.Mock(returncode=1, stdout="", stderr="gh: Not Found (HTTP 404)")
        with mock.patch.object(d.subprocess, "run", return_value=missing) as run:
            self.assertIsNone(gh.get("repos/a/b/contents/AGENTS.md", slow=True))
            self.assertIsNone(gh.get("repos/a/b/contents/AGENTS.md", slow=True))
        self.assertEqual(run.call_count, 1)

    def test_prune_removes_only_expired_files(self):
        gh = d.GitHub(self.dir, cache_hours=12, repo_cache_hours=168)
        fresh, old = self.write("fresh.json", "{}"), self.write("old.json", "{}")
        eight_days = time.time() - 8 * 24 * 3600
        os.utime(old, (eight_days, eight_days))
        self.assertEqual(gh.prune(), 1)
        self.assertTrue(os.path.exists(fresh))
        self.assertFalse(os.path.exists(old))

    def test_prune_ignores_file_removed_by_another_run(self):
        gh = d.GitHub(self.dir, cache_hours=12, repo_cache_hours=168)
        gone = mock.Mock(path=os.path.join(self.dir, "gone.json"), **{"stat.side_effect": FileNotFoundError})
        gone.name = "gone.json"
        with mock.patch.object(d.os, "scandir", return_value=[gone]):
            self.assertEqual(gh.prune(), 0)

    def test_stuck_gh_call_is_retried(self):
        gh = d.GitHub(self.dir, cache_hours=12, repo_cache_hours=168)
        ok = mock.Mock(returncode=0, stdout="[1]", stderr="")
        stuck = d.subprocess.TimeoutExpired("gh", d.GH_TIMEOUT)
        with mock.patch.object(d.subprocess, "run", side_effect=[stuck, ok]) as run:
            self.assertEqual(gh.get("repos/a/b/pulls"), [1])
        self.assertEqual(run.call_count, 2)
        self.assertEqual(run.call_args.kwargs["timeout"], d.GH_TIMEOUT)

    def test_shipped_lists_parse(self):
        for path in (d.WATCHLIST, d.SKIPLIST):
            entries = d.read_list(path)
            self.assertTrue(entries, path)
            for entry in entries:
                self.assertRegex(entry, r"^[\w.-]+/[\w.-]+(#\d+)?$", path)


if __name__ == "__main__":
    unittest.main(verbosity=1)
