# Compatibility Notes

This repository targets compatibility with the official `skills` CLI ecosystem.

## Official Distribution Contract

Primary install interface:

```bash
npx skills add beerjoa/skills
```

Supported patterns include:

- `npx skills add beerjoa/skills --skill <skill-id>`
- `npx skills add beerjoa/skills -a <agent>`
- `npx skills add beerjoa/skills -a <agent> -g`

## Skill Discovery Contract

A skill is considered discoverable when it follows all rules below:

- Path shape: `skills/<skill-id>/SKILL.md`
- `SKILL.md` frontmatter includes string fields `name` and `description`
- `name` is aligned with `<skill-id>` for predictable installation and filtering

## Agent Variability

Different agents may vary in:

- Installed directory path
- Whether support resources are loaded automatically
- How templates/references are surfaced during runtime

Design consequence:

- `SKILL.md` remains the minimum guaranteed behavior layer
- `references/`, `templates/`, and `scripts/` are optional enhancement layers unless `SKILL.md` explicitly requires them
- `bootstrap-project-docs` explicitly requires its bundled references and [three companion skills](skills/bootstrap-project-docs/references/required-skills.md), with conditional reference checks by stage; `domain-modeling` is credited as the glossary format source, not an additional dependency
- `extract-project-contributions` requires the rule and template files for its selected role; missing files are reported before extraction
- `change-risk-check`, `pr-self-review`, `implementation-summary`, and `repo-readme` provide minimal inline fallbacks when optional support files cannot be read

## Graceful Degradation Rule

If an environment ignores optional support files, the skill should still remain usable from:

- purpose
- inputs
- outputs
- procedure

all documented in `SKILL.md`. If a required reference is unavailable, the skill should report the missing resource and follow its documented prerequisite handling rather than silently skip the required guidance.

## Practical Verification

Recommended checks before release:

```bash
npx skills add beerjoa/skills --list
```

```bash
npx skills add beerjoa/skills --skill pr-self-review -a codex
```
