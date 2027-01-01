---
name: pr
description: "Use when writing a PR body."
---

Use this template for writing the PR body:

```markdown
## Problem

<Brief recap of the bug, gap, or goal this PR fixes>

## Solution

<Brief recap of the fix. Use a bullet list for multiple distinct changes.>

## Evidence

- **Before:** <screenshot, console output, or failing test run>
- **After:** <screenshot, console output, or passing test run>
```

## Sections

Start directly with the template. Keep every sentence short and direct. Use the project's domain terms from `GLOSSARY.md` when present.

### Problem

State what was broken, missing, or needed before this change. Keep it to one to three sentences. Name the concrete behaviour or failure.

### Solution

Recap the fix so a reviewer can scan it in under a minute. Write brief sentences for a single focused change. Use a bullet list when the PR makes multiple distinct changes. Name real files, symbols, flags, or endpoints when they help the reviewer.

### Evidence

Provide concrete before and after proof that the change works.

- For visual changes, attach before and after screenshots when the environment supports it.
- For behavioural changes, show exact test results or command output. Name the test that failed before and passes now.
