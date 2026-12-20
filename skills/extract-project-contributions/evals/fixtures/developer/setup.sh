#!/bin/sh
# Developer-mode eval fixture for extract-project-contributions.
#
# Usage: setup.sh <new-empty-dir>
#
# Creates a disposable standalone synthetic Git repository inside
# <new-empty-dir> and prints its git log so the runner can record the actual
# commit hashes; hashes are never hardcoded. Identity is fixture-local:
# Sample Developer <sample.developer@example.invalid> and
# Other Contributor <other.contributor@example.invalid>. The script writes
# only inside <new-empty-dir>, makes no network calls, changes no global or
# personal Git configuration, and commits no nested .git directory.

set -eu

if [ "$#" -ne 1 ]; then
  echo "usage: $0 <new-empty-dir>" >&2
  exit 2
fi

target=$1

if [ -e "$target" ]; then
  if [ ! -d "$target" ]; then
    echo "error: $target exists and is not a directory" >&2
    exit 2
  fi
  if [ -n "$(ls -A "$target")" ]; then
    echo "error: $target is not empty; pass a brand-new empty directory" >&2
    exit 2
  fi
else
  mkdir -p "$target"
fi

cd "$target"

# Isolate the disposable repository from inherited Git state and hooks.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_TEMPLATE_DIR
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
git -c init.defaultBranch=main init --template= -q
git config --local core.hooksPath /dev/null

commit_as() {
  _name=$1
  _email=$2
  _date=$3
  shift 3
  GIT_AUTHOR_NAME="$_name" GIT_AUTHOR_EMAIL="$_email" GIT_AUTHOR_DATE="$_date" \
  GIT_COMMITTER_NAME="$_name" GIT_COMMITTER_EMAIL="$_email" GIT_COMMITTER_DATE="$_date" \
  git -c commit.gpgsign=false commit --no-verify -q "$@"
}

# 2024-03-04 — feat(orders): add order validation (Sample Developer)
mkdir -p orders
cat > orders/validation.md <<'EOF'
# Order validation

## Required fields

An order is accepted only when it has a customer id, at least one order line,
and a total greater than zero. An order missing a required field is rejected
at creation with a field-level error.
EOF
git add orders/validation.md
commit_as "Sample Developer" "sample.developer@example.invalid" "2024-03-04T09:15:00+00:00" \
  -m "feat(orders): add order validation" \
  -m "Validate order creation: an order missing a required field is rejected at creation with a field-level error."

# 2024-03-05 — feat(payments): add refund export (Other Contributor)
mkdir -p payments
cat > payments/refund-export.md <<'EOF'
# Refund export

Monthly export of refunded transactions. Each exported row carries the
transaction id, the refund amount, and the refund date.
EOF
git add payments/refund-export.md
commit_as "Other Contributor" "other.contributor@example.invalid" "2024-03-05T16:45:00+00:00" \
  -m "feat(payments): add refund export" \
  -m "Add a monthly export of refunded transactions with transaction id, refund amount, and refund date."

# 2024-03-11 — fix(orders): reject invalid status changes (Sample Developer)
cat >> orders/validation.md <<'EOF'

## Allowed status transitions

An order status may move only along created -> paid -> shipped -> cancelled.
A status change outside this flow is rejected and the current status is kept.
EOF
git add orders/validation.md
commit_as "Sample Developer" "sample.developer@example.invalid" "2024-03-11T14:30:00+00:00" \
  -m "fix(orders): reject invalid status changes" \
  -m "Accept only the created -> paid -> shipped -> cancelled flow. An invalid status change is rejected and the current status is kept."

# 2024-03-12 — chore: format file (Sample Developer, formatting-only)
cat > orders/validation.md <<'EOF'
# Order validation

## Required fields

An order is accepted only when it has a customer id, at least one order
line, and a total greater than zero. An order missing a required field is
rejected at creation with a field-level error.

## Allowed status transitions

An order status may move only along created -> paid -> shipped ->
cancelled. A status change outside this flow is rejected and the current
status is kept.
EOF
git add orders/validation.md
commit_as "Sample Developer" "sample.developer@example.invalid" "2024-03-12T10:00:00+00:00" \
  -m "chore: format file" \
  -m "Rewrap lines in orders/validation.md. No content change."

echo "repository ready: $PWD"
echo "--- git log (hash, date, author, subject) ---"
git --no-pager log --date=short --pretty=format:'%H %ad %an %s'
echo
