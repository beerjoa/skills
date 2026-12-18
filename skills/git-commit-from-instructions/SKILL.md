---
name: git-commit-from-instructions
description: Use when a user asks to create a git commit from staged changes or only agent-authored edits, or to draft or commit a merge message, while following repository commit-message instructions and Git identity rules.
---

## Purpose

Generate a compliant commit message from repository policy and bundled instruction files, then commit only the intended scope under the intended Git identity. Stop before any write when policy, scope, or identity is unclear.

This skill is documentation-first and agent-agnostic. It works as an overlay on top of the host workflow.

## Use when

- The user says "commit staged changes" or equivalent.
- The user says "commit only what you changed" or equivalent.
- The user asks to follow repository commit instructions for commit message format.
- The user requests language-specific commit messages.
- The user asks for a merge commit message, or to commit a merge they already prepared.

## Do not use when

- The user asks for history rewriting, squashing, rebasing, amending, tagging, pushing, or force pushes.
- The user asks to include unrelated changes from the working tree.
- The repository does not have a clear commit scope yet.
- The user wants a merge performed. This skill never starts one.

## Inputs

- Requested mode: `staged-only`, `agent-only`, or a merge request (message only, or commit a prepared merge)
- Current git state (see Preflight)
- Current task context (for detecting agent-authored files)
- Language signals from user input
- Repository instructions: `AGENTS.md`, `CLAUDE.md`, and commit documents they reference
- Bundled fallback guides:
  - `references/git-commit-instructions.ko.md`
  - `references/git-commit-instructions.md`

## Outputs

- One commit that matches the requested scope, or only a drafted message when no commit was requested
- Commit message following the repository policy and the selected language guide
- The exact commit id and committed scope, or a precise stop reason
- Excluded staged, unstaged, and untracked content left exactly as found

## Interoperability

- Overlay-only: preserve host workflow ownership. Host, system, and user instruction precedence stays as the host defines it; this skill adds no override.
- Do not require Codex-only features or paths.
- Use standard git operations available across agent environments.

## Preflight

Complete steps 1 to 4 in order. They are read-only. Do not stage, and do not run any other command that changes the index, the working tree, Git config, or history, until all four have passed.

### 1. Git state and mode

Run and read all of these first:

- `git status --porcelain`
- `git diff --cached --name-status`
- `git diff --cached`
- `git diff --name-status`
- `git diff`
- `git ls-files --others --exclude-standard`
- `git rev-parse -q --verify MERGE_HEAD`

Then decide the mode and the candidate paths: the staged paths for `staged-only`, the agent-authored paths for `agent-only`, the paths the merge changes for a merge. Note exactly which paths are staged, unstaged, and untracked. All excluded content must still be there afterwards.

If `MERGE_HEAD` exists, a merge is pending, and this check comes before any ordinary mode. `staged-only` and `agent-only` must not commit a pending merge. Continue only under Merge Support, and only when the user explicitly asks to commit the merge or to draft its message. A request that would commit part of the merge (selected paths, only agent edits, only some staged paths) is a partial-merge request. For a partial-merge request, or any other commit request while a merge is pending, stop and ask.

### 2. Repository policy

Using the candidate paths from step 1, read the repository instructions that apply: `AGENTS.md` and `CLAUDE.md` at the repository root and in each directory down to every relevant path of the candidate scope, plus any commit-message document those files explicitly reference. Apply the host's precedence among them.

Report and stop before committing when a required policy file is unreadable or missing, or when two applicable rules are conflicting and host precedence does not settle it. Do not choose a side silently.

### 3. Language

Resolve the commit language in this order:

1. Explicit user request for this commit's language, such as "Write commit message in Korean".
2. Repository language rule from step 2, whether a default or a hard constraint.
3. Request language: Korean input selects Korean, anything else selects English.
4. English.

Treat a repository rule as a default only when it says so ("by default", "prefer", "unless asked"). Treat "must", "only", "always", "required", or an unqualified statement as a hard repository constraint. A default yields to an explicit user request. When an explicit user request conflicts with a hard repository constraint, stop and ask the user which applies. Without an explicit user request, a hard repository constraint applies as written, even when the request itself is in another language.

Repository rules for format, scope, and language outrank the bundled guides. Load exactly one bundled guide for the resolved language (`references/git-commit-instructions.ko.md` for Korean, `references/git-commit-instructions.md` for English) as a fallback for anything the repository rules leave open. If that file is missing or unreadable, stop and ask before committing.

### 4. Identity

Whenever a commit will be created, run `git var GIT_AUTHOR_IDENT` and `git var GIT_COMMITTER_IDENT`. Both reads must succeed, whether or not repository policy declares an identity requirement. A failed read, or an identity without a usable name and email, is a missing identity: stop and ask before staging anything. The reads report the identity Git would actually use, including environment overrides such as `GIT_AUTHOR_NAME` or `GIT_COMMITTER_EMAIL`, so do not rely on `git config` alone. Skip this step when only a message is being drafted.

- If repository policy declares an identity requirement, both identities must match it. If either is mismatched, or the declared account cannot be verified, stop and ask.
- If no identity requirement is declared, the current effective Git identity is the default once both reads have succeeded.
- Never change Git config, pass `-c user.*` overrides, or set `GIT_*` identity variables to force a match.
- Never infer, invent, or guess an email address. Verify a declared account against the user's own Git identity or this repository's commit history when available, not against a guessed hosting-service login.
- Do not put private data such as an email address in logs or reports. Where possible compare identities inside the command and print only the result, and report the role and the kind of mismatch instead of the address.

## Mode Rules

Both modes apply only when Preflight step 1 found no pending merge.

### `staged-only`

Use the already staged changes as the entire commit scope.

1. Confirm there is at least one staged change. An empty staging set is not a commit scope: stop and report "No changes to commit." (A merge-message-only request is a different mode; see Merge Support.)
2. Read the complete staged patch and build the message from it.
3. Commit with plain `git commit`.

Never stage or unstage files unless the user explicitly asks. If a path has both staged and unstaged changes, the commit takes the staged snapshot only and the unstaged part stays in the working tree.

### `agent-only`

Commit only changes the agent authored in the current task.

1. Use the candidate paths from task context and the Preflight git state.
2. Confirm every currently staged entry is clearly inside that approved scope. If any staged entry is unrelated, or a path mixes agent edits with user edits (staged or not), stop before any mutation and ask. Do not attempt partial staging.
3. Stage explicit paths only, and only paths whose whole staged and unstaged change is agent-owned.
4. Read the complete staged patch and verify the staged scope contains only agent-authored changes.
5. Commit with plain `git commit`.

## Merge Support

Merge support only drafts or commits a merge the user already prepared. Never start a merge, and do not rebase, amend, tag, or push here.

- **Message only.** When the user asks only for a merge message, draft it from the commits and diff between target and source, or from the pending merge's delta against its first parent, following repository policy and the language rules. Draft without staging or committing, and leave the repository exactly as found.
- **Commit a prepared merge.** Proceed only on an explicit request to commit that merge. Record `git rev-parse HEAD` (the target, first parent) and `git rev-parse MERGE_HEAD` (the source, second parent), and confirm the current branch and the merge source are the target and source the user named. Verify that `.git/MERGE_HEAD` holds exactly one commit (an octopus merge is out of scope), that no path is unmerged (a conflict means stop and report), and that the whole merge index is the approved scope with nothing staged that the merge did not bring. There is no partial mode: if anything is unrelated, ambiguous, or conflicted, stop before committing. Commit with plain `git commit` and the drafted message. Afterwards confirm the new commit has two parents, with `HEAD^1` equal to the recorded target SHA and `HEAD^2` equal to the recorded source SHA.

## Safety Checks

- Commit with plain `git commit` so exactly the index snapshot is committed. A pathspec, `git commit -a`, `--all`, `--only`, or `--include` reads the working tree and can sweep in unstaged changes.
- Never use `git add .`, `git add -A`, `git reset`, `git stash`, `git checkout --`, `git restore`, or `git clean`. Do not unstage, hide, or rewrite anyone's work to make a scope fit.
- If commit scope is empty, stop and report "No changes to commit."
- If detected scope includes unrelated changes, stop and ask for scope confirmation.
- If commit message cannot satisfy instruction constraints, revise message before commit.
- Never invent change intent not supported by the staged diff. If the request describes changes the diff does not show, write the message from the diff and say so.

## Procedure

1. Complete Preflight in order: git state and mode, policy, language, identity. Stop on any stop condition before changing anything.
2. Confirm the requested mode and the commit scope from the Preflight git state.
3. For `agent-only`, stage the agent-owned explicit paths. Otherwise stage nothing.
4. Read the complete staged patch and the context needed to understand it.
5. Verify the final staged scope, and re-check the identity.
6. Load the one bundled guide for the resolved language and draft the message from repository policy and the verified diff. If the user asked only for a message, draft it without staging or committing.
7. Only after the user asks you to commit, run plain `git commit`.
8. Share the result.

## Result

Report the exact commit id (`git rev-parse HEAD`), the committed paths, and the message. If you stopped, give a precise stop reason and what you need from the user. In both cases confirm with `git status --porcelain` that excluded staged, unstaged, and untracked content was preserved.

## References

- `references/git-commit-instructions.ko.md`
- `references/git-commit-instructions.md`
