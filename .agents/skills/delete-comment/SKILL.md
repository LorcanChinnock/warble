---
name: delete-comment
description: Delete code comments in Warble and lower the comment baseline, keeping each decision a comment held by moving it into its docs/architecture note and filing a sub-issue for each hack a comment excused. Use for /delete-comment, when `make lint` fails on "Comments are banned", or when asked to remove, clean up or audit comments.
---

# Delete comments

Warble bans code comments. `scripts/comments.py` finds them and `make lint` runs `scripts/comments.py --check`, which fails when a file has more comment lines than `scripts/comments-baseline.txt` allows, or fewer (lock that in with `--update-baseline`). A file missing from the baseline is allowed none. The baseline only goes down.

The why behind the code lives in the feature notes in `docs/architecture/`, which AGENTS.md tells every editor to read before changing a feature. Names and tests carry the what.

## Commands

```bash
scripts/comments.py --list [path]     # file:line: text for every comment line
scripts/comments.py --count [path]    # comment lines per file, then a total
scripts/comments.py --strip [path]    # delete the comment text; review the diff before keeping it
scripts/comments.py --check           # what make lint runs
scripts/comments.py --update-baseline # rewrite the baseline from today's counts; refuses if any file went up
```

It parses each language, so text inside a string or a YAML block (such as the review prompt in `claude-code-review.yml`) is not a comment. It skips `Vendor/` and doesn't count tool directives: shebangs, `# shellcheck`, `# macOS: <reason>` above a macOS `runs-on`, `// swift-tools-version`, `/* @directive */` markers such as `/* @vite-ignore */`, `x-release-please` markers, and the version tag after a pinned `uses:` SHA.

If you change `comments.py`, add the case that prompted it to `scripts/comments-cases/` and mark each real comment line `HIT`. `scripts/comments-test.py`, which `make lint` runs, fails if any marked line is missed or any other line is counted.

## Arguments

`/delete-comment` sweeps everything still in the baseline. `/delete-comment <path or folder>` sweeps only that path. If lint failed on a new comment, sweep the files it named.

## Steps

1. Work in a worktree under `~/dev/worktrees/` on a `chore/` branch, and create a GitHub issue first, as AGENTS.md says.
2. List the comments in scope: `scripts/comments.py --list <path>`. Group consecutive lines into blocks.
3. Classify each block:
   - **Tautology**: repeats what the names and code already show. Delete.
   - **Stale**: refers to code, files or behaviour that no longer exist or no longer match. Grep to prove it. Delete.
   - **Excuse**: covers a hack that should be fixed in code (for now, should really, known-wrong shortcut). A correct workaround for an OS bug is a decision, not an excuse. Delete, then file it (step 5).
   - **Decision record**: a non-obvious why, constraint, edge case or trade-off a future editor would get wrong. Delete, then move it into a note (step 4).
4. Decisions go in the `## Decisions` section at the end of the matching note in `docs/architecture/` (the table in AGENTS.md maps features to notes; build, CI, scripts and tests go in `tooling.md`). If the note already says it, add nothing. Use one bullet per decision: `- **Short title.** The why, plainly. (\`path\`, \`Symbol\`)`. Keep it short and in the repo's plain voice.
5. Excuses go on GitHub. Each one becomes a sub-issue of the open umbrella issue titled "Fix the hacks comments used to excuse" (`gh issue list --search 'in:title hacks comments'`; create the umbrella if none is open). Add it with `gh api repos/{owner}/{repo}/issues/<umbrella>/sub_issues -F sub_issue_id=<id>` (the issue's numeric `id`, from `gh api repos/{owner}/{repo}/issues/<n> --jq .id``. Keep each issue short: where the hack is, what's wrong, the better fix. Never fix the hack in the same PR.
6. Edit carefully. Delete only comment text, and remove the whitespace before a trailing comment. Don't leave the double blank lines, or the blank line just inside `{` or `}`, that a deletion creates. If deleting a comment would leave invalid code (such as an empty `case` or closure body), give it real code, such as `break` or `{}`, rather than keeping the comment.
7. Run `scripts/comments.py --update-baseline`, then `make lint` and `make test`, plus `make test-linux` if you touched WarbleModel. Commit the edits, the notes and the new baseline together.
8. Report the counts per category, the lines shed (`git diff --shortstat`), and the sub-issues filed.

## Don'ts

- Don't raise a number in the baseline or add a file to it to make lint pass. Delete the comment instead.
- Don't swap a comment for a string literal, an unused variable or a log line that does the same job.
- Don't rename symbols or restructure code in the same PR. If a name needs the comment to make sense, file it as an excuse.
