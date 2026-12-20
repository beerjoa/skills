# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- Updated `git-commit-from-instructions` to resolve repository policies before staging, verify effective Git identities, and distinguish merge-message drafting from authorized commits.
- Updated `bruno-api` to compare API contracts independently of route identities and preserve existing request files, shared variables, and custom settings during updates.
- Added portable evaluation scenarios for commit safety and Bruno collection updates.
- Updated `bootstrap-project-docs` to check companion resources by stage and support host- or user-provided installation paths.
- Replaced machine-specific `extract-project-contributions` evaluation inputs with synthetic developer, planner, and designer fixtures.
- Added minimal missing-reference fallbacks to `change-risk-check`, `pr-self-review`, `implementation-summary`, and `repo-readme`.

### Fixed

- Corrected Bruno environment block syntax, ordered smoke request layout, and filename collision handling.

## [0.2.0] - 2026-12-18

### Added

- Added `extract-project-contributions`, the first `career` profile skill for source-grounded developer, planner, and designer project contribution extraction.
- Added `bruno-api`, a root-cataloged skill that generates or updates Bruno collections from backend source code for environment-level API validation.
- Added `bruno-api` guidance for `collection.bru`-aware output structure, final validation, and conservative update behavior for existing Bruno files.
- Added `bootstrap-project-docs` for implementation-grounded engineering and onboarding documentation across full-stack, backend-only, and frontend-only projects.
- Added glossary-based domain terminology normalization to `bootstrap-project-docs`, preserving actual identifiers and reusing existing glossary contexts when available.

## [0.1.2] - 2026-04-04

### Changed

- Shifted distribution model to official `npx skills add beerjoa/skills` usage.
- Reworked root docs around install-first flow with profile install commands.
- Moved manual copy guidance to troubleshooting-only fallback.
- Split README into English base (`README.md`) and Korean translation (`README.ko.md`).
- Removed Korean summary sections from non-README root docs for English-only base docs.

## [0.1.1] - 2026-03-30

### Added

- Added new `git-commit-from-instructions` overlay skill with `staged-only` and `agent-only` modes.
- Added language-specific commit instruction references:
  - `skills/git-commit-from-instructions/references/git-commit-instructions.ko.md`
  - `skills/git-commit-from-instructions/references/git-commit-instructions.md`

## [0.1.0] - 2026-03-30

### Added

- Initial overlay-skill catalog structure for `beerjoa/skills`.
- Root interoperability and compatibility documentation.
- Profile bundles for core, review, and future career overlays.
- Initial five overlay skills:
  - `pr-self-review`
  - `change-risk-check`
  - `implementation-summary`
  - `repo-readme`
  - `requirement-gap-check`
