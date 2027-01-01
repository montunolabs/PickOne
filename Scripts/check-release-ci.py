#!/usr/bin/env python3
"""Fail unless the release workflows passed in full on one exact commit.

A green run is not enough: the iOS workflow also finishes green when it skips
the build steps for a documentation-only change.

usage: check-release-ci.py OWNER/REPO COMMIT_SHA
"""

import json
import os
import sys
import urllib.parse
import urllib.request

REQUIRED_STEPS = {
    "ios.yml": {"Unit tests", "Analyze", "Build release", "Inspect app bundle"},
    "ios-ui.yml": {"Run UI journeys"},
}


def find_problem(runs, jobs_of, required_steps):
    """Return why the newest run does not prove the commit, or None."""
    # A pull request run tests a merge commit, not the commit it reports.
    runs = [run for run in runs if run["event"] != "pull_request"]
    if not runs:
        return "has not run on this commit"
    newest = max(runs, key=lambda run: run["run_number"])
    if newest["status"] != "completed":
        return f"has not finished: {newest['html_url']}"
    if newest["conclusion"] != "success":
        return f"ended as {newest['conclusion']}: {newest['html_url']}"
    passed = {
        step["name"]
        for job in jobs_of(newest["id"])
        for step in job["steps"]
        if step["conclusion"] == "success"
    }
    missing = sorted(required_steps - passed)
    if missing:
        return f"skipped {', '.join(missing)}: {newest['html_url']}"
    return None


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    repository, sha = sys.argv[1:]

    def get(path, **query):
        url = f"https://api.github.com/repos/{repository}/actions/{path}"
        request = urllib.request.Request(f"{url}?{urllib.parse.urlencode(query)}")
        request.add_header("Accept", "application/vnd.github+json")
        token = os.environ.get("GITHUB_TOKEN")
        if token:
            request.add_header("Authorization", f"Bearer {token}")
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.load(response)

    def jobs_of(run_id):
        return get(f"runs/{run_id}/jobs", per_page=100)["jobs"]

    failed = False
    for workflow, steps in REQUIRED_STEPS.items():
        runs = get(f"workflows/{workflow}/runs", head_sha=sha, per_page=100)
        problem = find_problem(runs["workflow_runs"], jobs_of, steps)
        print(f"error: {workflow} {problem}" if problem else f"{workflow} passed")
        failed = failed or problem is not None
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
