# Repository policy

## Commit and merge messages

- Write commit and merge messages in English by default. Use another language only when the user explicitly asks for it for that commit.
- Follow Conventional Commits. The `git-commit-from-instructions` skill and its bundled guides apply.

## Git identity

- Author and committer must be the beerjoa identity already used by this repository's commit history.
- Before committing, merging, or tagging, run `git var GIT_AUTHOR_IDENT` and `git var GIT_COMMITTER_IDENT`, which include environment overrides. Compare both with the author identity of this repository's existing commits (`git log --format='%an <%ae>'`), not with a guessed hosting-service login. Do the comparison inside the command and print only match or mismatch.
- If an identity is missing, differs, or cannot be verified, stop and ask. Never infer, invent, or guess an email address, and never change Git config to make it match.
- Do not print email addresses in logs, reports, messages, or committed files.

## Repository actions

- Commit, merge, push, tag, and release only when the user explicitly asks. Never rewrite history or force-push.
- Never include unrelated working-tree changes or another person's staged work in a commit.

## Published skill files

- Files under `skills/` contain only instructions, relevant references, and synthetic portable eval fixtures.
- Do not add local logs, generated eval output, personal paths, plugin configuration, secrets, or real accounts.
