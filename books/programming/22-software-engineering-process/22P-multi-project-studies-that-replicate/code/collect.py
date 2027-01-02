"""Refresh the public snapshot; retain only fields needed for delay analysis."""
import csv
from datetime import datetime
import json
import os
from pathlib import Path
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen


CUT = int(datetime.fromisoformat("2026-12-31T23:59:59+00:00").timestamp())
ROOT = "https://api.github.com/repos/"


def seconds(stamp):
    return int(datetime.fromisoformat(stamp.replace("Z", "+00:00")).timestamp())


def fetch(path, missing_ok=False):
    headers = {
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "AItoBit-22P-public-metadata-study",
    }
    token = os.environ.get("GH_TOKEN")
    if token:
        headers["Authorization"] = f"Bearer {token}"
    for attempt in range(3):
        try:
            with urlopen(Request(ROOT + path, headers=headers), timeout=20) as response:
                return json.load(response), (response.headers.get("Link") or "")
        except HTTPError as error:
            if error.code == 404 and missing_ok:
                return None, ""
            if error.code not in (429, 500, 502, 503, 504) or attempt == 2:
                raise RuntimeError(f"GitHub metadata request failed with HTTP {error.code}: {path}") from None
            time.sleep(2 ** attempt)
    raise RuntimeError("unreachable retry boundary")


def reviews(project, number):
    for page in range(1, 11):
        records, links = fetch(f"{project}/pulls/{number}/reviews?per_page=100&page={page}")
        yield from records
        if 'rel="next"' not in links:
            return
    raise RuntimeError(f"Review history for {project} #{number} exceeds the snapshot page limit")


def observe(project, number):
    pr, _ = fetch(f"{project}/pulls/{number}", missing_ok=True)
    if pr is None:
        return "no_public_pr", None
    created = seconds(pr["created_at"])
    if created > CUT:
        return "after_cutoff", None
    author = (pr.get("user") or {}).get("id")
    if author is None:
        return "missing_author", None
    qualifying = []
    for review in reviews(project, number):
        user = review.get("user") or {}
        stamp = review.get("submitted_at")
        if user.get("type") != "User" or user.get("id") in (None, author) or not stamp:
            continue
        if review.get("state") not in {"APPROVED", "CHANGES_REQUESTED", "COMMENTED", "DISMISSED"}:
            continue
        submitted = seconds(stamp)
        if created <= submitted <= CUT:
            qualifying.append(submitted)
    if not qualifying:
        return "no_qualifying_review", None
    return "included", (created, min(qualifying))


def main():
    Path("data").mkdir(exist_ok=True)
    with (
        Path("code/cohorts.csv").open(newline="") as manifest,
        Path("data/delays.csv").open("w", newline="") as cohort,
        Path("data/disposition.csv").open("w", newline="") as dispositions,
    ):
        metrics = csv.writer(cohort)
        audit = csv.writer(dispositions)
        metrics.writerow(("project", "number", "opened_utc", "first_review_utc"))
        audit.writerow(("project", "number", "disposition"))
        for window in csv.DictReader(manifest):
            project = window["project"]
            counts = {}
            for number in range(int(window["first"]), int(window["last"]) + 1):
                disposition, pair = observe(project, number)
                counts[disposition] = counts.get(disposition, 0) + 1
                audit.writerow((project, number, disposition))
                if pair is not None:
                    metrics.writerow((project, number, *pair))
            print(project, counts, flush=True)


if __name__ == "__main__":
    main()
