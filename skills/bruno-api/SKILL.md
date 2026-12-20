---
name: bruno-api
description: Use when the user explicitly mentions Bruno and asks to create, update, or refresh .bru API collections or Bruno environment files from backend source code for environment-level API validation. Passive trigger — do NOT activate for general API testing, Swagger/Postman tasks, or backend development questions that do not explicitly mention Bruno.
---

## Purpose

Generate structured, environment-aware Bruno collections from backend project source code. The skill explores the project, detects the framework, extracts routes, and produces a Bruno collection optimized for **validating that deployed environments serve working APIs from an external consumer's perspective**.

This is complementary to project-internal e2e tests. Bruno collections validate real environments (local/dev/staging/prod), not the internal test suite.

## Use when

- The user explicitly asks to create or update Bruno collections for their project.
- The user says things like "generate Bruno collection", "create .bru files", "set up Bruno", "API collection for testing".
- The user has a backend project that can be mapped by framework adapters (NestJS, Spring Boot, FastAPI) and wants environment-level API validation.
- The user asks to update an existing Bruno collection after adding/changing endpoints.

## Do not use when

- The user wants to run Bruno tests (that's a CLI/UI action).
- The user is working on a frontend-only project with no API server.
- The user needs to write project-internal e2e tests (use the project's test framework instead).

## Inputs

- **Project path** — the backend project root directory (defaults to current working directory)
- **Framework type** — optionally specified; otherwise auto-detected
- **Environments** — which environments to generate (local, dev, staging, prod; defaults to all detected)
- **Explicit adjustments** — user may override any inferred values during Confirm phase

## Outputs

- A `bruno/` directory under the project root containing:
  - `bruno.json` — collection metadata
  - `collection.bru` — collection-level settings, shared auth/headers, and docs
  - `environments/<env>.bru` — per-environment variables
  - `api/<module>/<METHOD>.<name>.bru` — one request per endpoint
  - `core/POST.auth-token.bru` — auth token acquisition (if auth detected)
  - `core/GET.health.bru` — health check
  - `smoke/<flow>/<NN>.<METHOD>.<name>.bru` — one request per step of a multi-step flow (e.g., `smoke/signup-login/01.POST.signup.bru`)

## Interoperability

- This skill generates files; it does not run Bruno or interact with Bruno CLI. Never send requests to a target API.
- If OpenAPI/Swagger files exist, consult them for response schemas but do NOT replace route extraction with them — source code is the ground truth.
- If `bruno/` already exists, operate in **update mode** — preserve untouched files, create new ones, flag stale ones. Never silently delete, rename, migrate, or overwrite existing collection content, including custom headers, docs, scripts, assertions, variables, and environments.
- If no framework adapter matches the project, explicitly report that no adapter matched and stop before writing files.
- Overlay-only: the host agent retains full control over file operations and user interaction.

## Procedure

The skill follows four phases: **Explore → Infer → Confirm → Apply**

### Phase 1: Explore

Read the project environment to understand what you're working with:

1. **Detect project type.** Check for build files in order:
   - `package.json` → Node.js project
   - `build.gradle` / `build.gradle.kts` → Gradle (Spring Boot)
   - `pom.xml` → Maven (Spring Boot)
   - `requirements.txt` / `pyproject.toml` / `Pipfile` → Python

2. **Detect framework via adapters.** Evaluate each adapter's `detect()` signal on the project root. Stop on first match. The matched adapter is used for all subsequent route/auth/env extraction.

   Adapter order:
   - NestJS adapter
   - Spring Boot adapter
   - FastAPI adapter

   If none match, report no supported adapter match and stop.

3. **Extract routes.** Run the matched adapter's `extractRoutes()`. This returns an array of `Route` objects with method, path, module, handler name, auth requirement, and parameter info.

4. **Detect auth.** Run `extractAuthConfig()` to determine:
   - Auth type (JWT, API Key, Basic, Session, None)
   - Login/signup endpoint details (for token acquisition)
   - Auth header format (Authorization: Bearer <token>, etc.)

5. **Extract env hints.** Run `getEnvHints()` to identify environment variables relevant to the Bruno collection (base URL patterns, ports, etc.).

6. **Check for existing Bruno.** Look for `bruno/` directory in the project root. If found, read `bruno.json`, `collection.bru`, every `folder.bru`, every `environments/*.bru`, and every `.bru` request including its auth mode, headers, vars, scripts, and assertions. Inventory API requests (`api/`) separately from helper (`core/`) and smoke (`smoke/`) files, and record each request's effective auth (request → folder → collection) and every `{{variable}}` it uses.

7. **Check for OpenAPI docs.** If `openapi.yaml`, `swagger.json`, etc. exist, read them for response structure hints (optional enrichment).

### Phase 2: Infer

Build the full Bruno collection model from exploration results:

1. **Group routes into modules** using the adapter's module assignment. Routes without a clear module go into `api/core/`.
   Reserve top-level `core/` for cross-cutting requests like auth-token and health.

2. **Infer auth flow.** If auth is detected, plan a token acquisition request. Identify the login endpoint and response field containing the token.
   Store the inferred token field name as `token_field` in the environment `vars` so the auth script reads it with `bru.getEnvVar("token_field")`.

3. **Infer smoke flows.** Analyze route relationships to construct meaningful user-journey sequences, only where source evidence supports every step:
   - signup → login → protected resource
   - login → create → get-by-id → list
   - login → create → update → list (the flow created the resource it updates)
   These are derived from path naming conventions (e.g., `/auth/signup` + `/auth/login` + `/users/:id`).

4. **Build environment configs.** For each requested environment:
   - `local` → base_url derived from framework port convention (3000 for NestJS/Node, 8080 for Spring Boot, 8000 for FastAPI)
   - `dev` / `staging` / `prod` → base_url placeholder with convention-based hint
   - If a global API prefix exists (for example NestJS `app.setGlobalPrefix('api')`), include it in `base_url`

5. **Design response asserts for each endpoint:**
   - Status code priority: explicit source annotation/config (for example `@HttpCode`) → framework default by method
   - Key field existence from controller return types / OpenAPI hints
   - Error status codes for 4xx scenarios (400, 401, 403, 404)

6. **Separate identity from contract** for update mode. Never infer one from the other.
   - **Identity key** = `<METHOD> <normalized-path>`. Normalize every dynamic segment to `:param` (`/users/{id}`, `/users/:id`, and `/users/:userId` are one identity). Count the effective prefix (global prefix, context path, router prefix) exactly once: if `base_url` already ends with it, the request path must not repeat it.
   - **Contract** = effective auth (type, header, requirement), required path/query/body fields and types, expected success status, and response structure, each only when the source confirms it. Optional or unknown facts stay unknown: never invent auth, status, or response fields. Keep a source pointer (`file:line`) for each changed fact.
   - Source parameter names and request variable names are independent: a renamed source parameter is not a variable rename.

### Phase 3: Confirm

Present the inferred collection plan to the user before creating any files:

```
Detected: <framework> project at /path/to/project
Framework: <framework-name> (<version-if-known>)
Modules found: auth(3), users(5), products(4), orders(6)
Auth: JWT — POST /api/auth/login returns { accessToken }
Environments: local, dev, staging (3 files)
Smoke flows: 2 detected
  - signup → login → GET /users/me
  - login → POST /orders → GET /orders → GET /orders/:id
Existing bruno/: not found

Shall I generate the Bruno collection? [Y/n]
```
Let the user confirm, adjust environments, or exclude specific modules/endpoints. If user makes adjustments, update the model accordingly before proceeding.

In update mode, the plan also lists, per path: add / patch in place / unchanged / stale / needs decision; each changed contract field with its source pointer; shared-config effects (collection/folder auth, environment keys) and the requests they touch; stale files; ambiguous matches; unresolved variables and auth (names only, never secret values); and any existing environment file that does not parse under the documented grammar. Apply only what the user approves.

### Phase 4: Apply

Generate all Bruno collection files:

1. **`bruno/bruno.json`**

```json
{
  "version": "1.0",
  "name": "<project-name> API",
  "type": "collection",
  "presets": {
    "requestType": "http",
    "requestUrl": "{{base_url}}"
  }
}
```

2. **`bruno/collection.bru`**

Use this file for collection-level settings that should not be duplicated across every request:
- shared `headers` (for example `Content-Type`)
- collection-level `auth` defaults where inheritance is appropriate
- shared collection docs

Example (JWT detected; use `mode: none` when no auth is detected):
```
auth {
  mode: bearer
}

auth:bearer {
  token: {{auth_token}}
}

headers {
  Content-Type: application/json
}

docs {
  # <project-name> API

  Generated for environment-level API validation from backend source code.
}
```

Each request carries exactly one effective credential. Compute it per request: the request's own auth block, else the folder's, else the collection's — plus any `Authorization` header inherited from folder/collection `headers`. Recommend `auth: inherit` only when that parent mechanism is what the source confirms; a request whose source requirement differs gets its own matching auth block instead. `auth: none` disables an inherited mechanism but does not remove an inherited `Authorization` header — a request that must be unauthenticated also suppresses that header per-request, or the parent must change, which affects every sibling that inherits it: list them and ask first. Do not add an `Authorization` header to a request that inherits or declares auth.

3. **`bruno/environments/<env>.bru`**

The file name selects the environment. Use the documented grammar: a `vars { ... }` block and an optional `vars:secret [ ... ]` list of secret names. `vars:<env-name>` is not valid.
```
vars {
  base_url: http://localhost:3000/api
  token_field: accessToken
  test_user_email: user@example.invalid
}

vars:secret [
  test_user_password
]
```

Secret values never go in the file. Runtime values (the token, ids produced by a flow) are set with `bru.setVar`, not declared here and not written with `bru.setEnvVar` (v4 persists it to disk). Read an env value with `bru.getEnvVar` only when it is declared here.

Common values shared across the collection can live in `collection.bru` when that reduces duplication. Keep `bruno.json` focused on collection metadata/configuration.

4. **`bruno/api/<module>/<METHOD>.<name>.bru`**

File naming rule: `<name>` is deterministic kebab-case and framework-agnostic.

Naming algorithm (in order):
1. Keep the name of any existing request that still matches the route. Never rename a valid existing file.
2. If adapter provides an operation identifier (`operationId` or equivalent), normalize it to kebab-case and use it.
3. Otherwise derive semantic names from method + normalized path:
   - `GET /resources` -> `list-resources`
   - `GET /resources/:id` -> `resource-by-id`
   - `POST /resources` -> `create-resource`
   - `PUT|PATCH /resources/:id` -> `update-resource`
   - `DELETE /resources/:id` -> `delete-resource`
   - any other route -> the handler name in kebab-case
4. If the chosen path is already taken (compare case-insensitively) by a file with a different or unknown identity, or by another route in this run, use `<name>-<slug>`, where `<slug>` is the slug of the **full** normalized route (`/users/me/preferences` -> `users-me-preferences`, `:param` -> `param`), not just the terminal segment. If `<name>-<slug>` is also taken, make the name `<name>-<slug>-<hash>`, where `<hash>` is the first eight hex characters of the SHA-256 of the canonical `<METHOD> <path>`, lengthened until unique; if the full hash is occupied, report the conflict and ask.
5. Never overwrite a file. If the route's identity itself is ambiguous, stop and ask before assigning any name. A rerun for the same route reuses the path it already has.

Each endpoint file contains:
- Request URL and method
- Body (for POST/PUT/PATCH)
- Per-request auth override only when the request differs from `collection.bru`
- A `tests` block with status + structure validation

Example:
```
meta {
  name: GET /users
  type: http
  seq: 1
}

get {
  url: {{base_url}}/users
  body: none
  auth: inherit
}

tests {
  test("returns 200 and a user list", function () {
    expect(res.status).to.equal(200);
    expect(res.body).to.be.an('array');
  });
}
```

5. **`bruno/core/POST.auth-token.bru`** (if auth detected)

Captures the token as a runtime variable for subsequent requests:
```
script:post-response {
  const tokenField = bru.getEnvVar("token_field");
  bru.setVar("auth_token", res.body[tokenField]);
}

tests {
  test("login returns a token", function () {
    expect(res.status).to.equal(200);
    expect(res.body).to.have.property(bru.getEnvVar("token_field"));
  });
}
```

6. **`bruno/core/GET.health.bru`**

Simple health check endpoint if detected.

7. **`bruno/smoke/<flow>/<NN>.<METHOD>.<name>.bru`**

One HTTP request per file; `<NN>` is the zero-padded step number and `meta.seq` equals it, so ordered folder runs follow the flow. A step passes data forward with `bru.setVar`; the step that sets a variable comes before every step that reads it.
```
// smoke/signup-login/01.POST.signup.bru
script:post-response {
  bru.setVar("user_id", res.body.id);
}
```
Generate only flows the source supports, with synthetic placeholder inputs. Never run a flow. Default flows are non-destructive: create the resource they exercise, then read it back. Include a destructive step — a delete, or any write to data the flow did not create — only when the user explicitly asks for it, and name it in Confirm for approval.

8. **Validate generated Bruno artifacts.** Run this validation before considering the collection complete:
   - If Bruno publishes an official public schema for `bruno.json`, validate the generated file against it.
   - If no official public `bruno.json` schema is available, do a lightweight consistency check instead:
     - `bruno.json` exists and parses as JSON
     - `bruno.json` contains `name` and `type: "collection"`
     - `collection.bru` exists
     - `collection.bru` contains a non-empty `docs {}` block with no placeholder text like `TODO` or `TBD`
     - at least one environment file exists under `environments/`
     - representative request files contain `meta` plus an HTTP block (`get`, `post`, `put`, `patch`, or `delete`)
     - representative request files include either explicit auth or intentional inheritance plus at least one validation block (`tests` or `script:post-response`)
   - Check that environment files use only `vars {}` / `vars:secret []`, that every `{{variable}}` a request uses resolves to an environment key, a runtime variable set earlier in the flow, or collection config, and that smoke steps have unique ascending `meta.seq`.
   - Report these as structural checks. Claim a parse only when a Bruno parser (for example `@usebruno/filestore`) actually ran on the files.

9. **Update mode.** If `bruno/` already exists, match every source route to the inventory by identity key, then compare contracts. Files in `core/` and `smoke/` are helpers; never count them as duplicate API requests.
   - **needs decision** → two or more API files for one identity, an unresolved URL or interpolation, or an unsupported DSL. Report the files and ask before choosing. Never call a route stale because matching failed.
   - **unchanged** → identity matches and every confirmed contract field is equivalent. Leave the bytes untouched; do not reformat, reorder, or retouch headers, docs, `seq`, or assertions.
   - **patch in place** → identity matches but a confirmed contract field differs (auth, required path/query/body field or type, success status, response structure). Edit only the lines that carry the changed fact, keep the filename, and keep custom headers, docs, scripts, and assertions. List any existing assertion or header that conflicts with the new contract in Confirm and change it only when approved.
   - **add** → no identity match. Create a new file with the naming algorithm.
   - **stale** → the identity is gone from source (after ambiguity is ruled out). Keep the file. Add one entry to `bruno/stale-routes.txt` (`Stale request: <path>`, `Route: <METHOD> <path>`, `Reason: ...`); never add a second entry for the same file. A structural path change is a stale old route plus an add; do not migrate the old file.
   - **Auth.** Compare the effective auth mechanism and headers across the request, folder, and collection. Use `inherit` only when the parent mechanism matches the confirmed source requirement; otherwise use an explicit request-level mechanism. `auth: none` does not remove a separately inherited `Authorization` header: ensure that header is suppressed for a public request, or ask before editing if isolation is unsafe. Unknown auth stays unresolved and is reported, not guessed in either direction. An unresolved extra guard does not erase an independently established requirement; keep that fact and report the extra layer. Edit shared auth only when necessary, list every affected request, and ask first.
   - **Parameter rename** (`:userId` → `:id`, same structural path) → same identity. Keep the filename and the `{{userId}}` placeholder; update only descriptive text (`meta.name`, docs) to show `:id`. A request variable is not a source parameter label.
   - **Variables.** Never globally rename or delete a variable. Before touching one, search every consumer: requests (including stale ones), scripts, folder/collection config, and environment files; if any consumer remains, leave the key as it is. Never replace a variable with a hardcoded literal.
   - **New variable.** Only for a variable a new or patched request needs: reuse an existing compatible key, otherwise add one distinct key to `vars {}` with a clearly synthetic placeholder value and report it. Report unresolved references that have no safe value; do not invent IDs, tokens, or passwords.
   - **Environment preservation.** Existing environment files stay byte-identical except for an added key. An existing file that does not parse under the documented grammar (for example `vars:staging { ... }`) is reported with the minimum repair; rewrite it only after approval.
   - **Existing smoke files** (`smoke/smoke.<flow>.bru`) are not migrated. Review which routes they call; flag a flow stale when it depends on a stale route.
   - **Rerun.** A second update with no source change makes no edits and adds no stale entries.

## Adapter Scope and Behavior

- Adapter architecture is framework-agnostic by design. Do not hardcode NestJS-only assumptions into generic phases.
- Framework-specific extraction rules live in `references/framework-adapters.md` and are applied only after adapter selection.
- When extending support, add a new adapter section and keep Explore/Infer/Confirm/Apply flow unchanged.

## Framework Adapter Specification

The framework adapter interface and available implementations are documented in `references/framework-adapters.md`. Read this file during the **Explore** phase to understand how to extract routes and auth info for the detected framework.

Available adapter specs:
- **NestJS** — concrete extraction strategy documented
- **Spring Boot** — adapter strategy documented for implementation
- **FastAPI** — adapter strategy documented for implementation

## References

- `references/framework-adapters.md` — Adapter interface and implementations
- Bruno file format: each `.bru` file is plain text with sections (`meta`, `get`/`post`/etc., `headers`, `body`, `script:pre-request`, `script:post-response`, `tests`)
- Bruno environment files: the file name is the environment name; the body uses `vars { key: value }` and `vars:secret [ name ]`
- Bruno runtime variables: `bru.setVar` / `bru.getVar` are runtime-only; `bru.setEnvVar` persists to disk in Bruno v4
- Bruno variable interpolation: `{{variableName}}`
- Official public schema guidance is documented for OpenCollection YAML. Do not assume a public `bruno.json` schema exists unless Bruno documentation explicitly provides one.
