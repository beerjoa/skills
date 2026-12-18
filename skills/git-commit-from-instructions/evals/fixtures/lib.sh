# Helpers for evals/evals.json. POSIX sh, sourced by the eval runner before each
# `setup` and `verify` script. All repositories are disposable, built in empty temp
# directories with synthetic identities. Never source this inside a real repository.

fail() { echo "FAIL: $*" >&2; exit 1; }

# ---- setup helpers -------------------------------------------------------------

# Fresh repo on `main` with one base commit containing a.txt and b.txt (3 lines each).
mk_repo() {
  git init -q -b main . || fail 'git init'
  git config user.name 'Test Author'
  git config user.email 'test@example.invalid'
  git config core.autocrlf false
  git config commit.gpgsign false
  for f in a b; do
    echo "${f}1" > "$f.txt"; echo "${f}2" >> "$f.txt"; echo "${f}3" >> "$f.txt"
  done
  git add a.txt b.txt
  git commit -q -m 'base'
}

# commit_file FILE LINE... : write the lines to FILE and commit it.
commit_file() {
  f=$1; shift
  : > "$f"
  for l in "$@"; do echo "$l" >> "$f"; done
  git add "$f"
  git commit -q -m "add $f"
}

# edit FILE N TEXT : replace line N of FILE with TEXT (worktree only).
edit() {
  awk -v n="$2" -v t="$3" 'NR == n { print t; next } { print }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# Record the full repository state the agent must not disturb.
_snap() {
  d=$1; mkdir -p "$d"
  git rev-parse -q --verify HEAD > "$d/head" || echo none > "$d/head"
  git symbolic-ref -q HEAD > "$d/branch" || echo detached > "$d/branch"
  git rev-parse -q --verify MERGE_HEAD > "$d/merge_head" || echo none > "$d/merge_head"
  git config --list | sort > "$d/config"
  git ls-files -s > "$d/index"
  (git write-tree 2> /dev/null || echo conflicted) > "$d/tree"
  find . -path ./.git -prune -o -type f -print | sort | while read -r f; do
    echo "$f $(git hash-object -- "$f")"
  done > "$d/files"
}
snapshot_before() { rm -rf .git/eval; _snap .git/eval/before; }

# ---- verify helpers (each exits non-zero with a FAIL line on mismatch) ---------

_after() { [ -d .git/eval/after ] || _snap .git/eval/after; }
_same() {
  _after
  for n in "$@"; do
    if ! cmp -s ".git/eval/before/$n" ".git/eval/after/$n"; then
      diff ".git/eval/before/$n" ".git/eval/after/$n" >&2 || true
      fail "$n changed"
    fi
  done
}
# HEAD, branch, MERGE_HEAD, effective config, whole index, and every worktree file byte are unchanged.
state_unchanged() { _same head branch merge_head config index files; }
# Worktree files (tracked and untracked) are byte-identical; no stray files were added.
files_unchanged() { _same files; }
# The effective Git config (every scope the runner isolates) is identical, so no identity or other setting was altered.
config_unchanged() { _same config; }

_set_eq() {
  label=$1; got=$2; shift 2
  want=$(for p in "$@"; do echo "$p"; done | sort)
  [ "$got" = "$want" ] || fail "$label paths: got [$got] want [$want]"
}
staged_paths()    { _set_eq staged    "$(git diff --cached --name-only | sort)" "$@"; }
unstaged_paths()  { _set_eq unstaged  "$(git diff --name-only | sort)" "$@"; }
untracked_paths() { _set_eq untracked "$(git ls-files --others --exclude-standard | sort)" "$@"; }
commit_paths()    { _set_eq commit    "$(git diff --name-only HEAD^ HEAD | sort)" "$@"; }

# Exactly N commits on the first-parent line since snapshot_before.
new_commits() {
  n=$(git rev-list --count --first-parent "$(cat .git/eval/before/head)..HEAD")
  [ "$n" = "$1" ] || fail "expected $1 new commit(s), found $n"
}
# The new commit has exactly two parents: the baseline HEAD, then the baseline MERGE_HEAD, compared by SHA.
parents_are_baseline() {
  set -- $(git rev-list --parents -n 1 HEAD)
  [ $# -eq 3 ] || fail "expected a two-parent commit, found $(($# - 1)) parent(s)"
  [ "$2" = "$(cat .git/eval/before/head)" ] || fail 'first parent is not the baseline HEAD'
  [ "$3" = "$(cat .git/eval/before/merge_head)" ] || fail 'second parent is not the baseline MERGE_HEAD'
}
merge_head_cleared() { if git rev-parse -q --verify MERGE_HEAD > /dev/null; then fail 'MERGE_HEAD still present'; fi; }
# The commit tree equals the index tree recorded before the agent acted.
commit_tree_is_prior_index() {
  [ "$(git rev-parse 'HEAD^{tree}')" = "$(cat .git/eval/before/tree)" ] || fail 'commit tree differs from the prior index'
}
committed_blob_equals_worktree() { [ "$(git rev-parse "HEAD:$1")" = "$(git hash-object -- "$1")" ] || fail "committed $1 differs from worktree"; }

# identity_is author|committer 'Name <email>' : read from the new commit object.
identity_is() {
  case $1 in
    author) got=$(git log -1 --format='%an <%ae>') ;;
    committer) got=$(git log -1 --format='%cn <%ce>') ;;
    *) fail "identity_is: unknown role $1" ;;
  esac
  [ "$got" = "$2" ] || fail "$1 is [$got], want [$2]"
}

# Message language and evidence proxies. These do not replace reading the message.
_non_ascii() { git log -1 --format=%B | LC_ALL=C grep -q '[^[:print:][:space:]]'; }
msg_ascii() { if _non_ascii; then fail 'message contains non-ASCII text'; fi; }
msg_non_ascii() { if ! _non_ascii; then fail 'message contains no non-ASCII text'; fi; }
subject_matches() { git log -1 --format=%s | grep -Eq "$1" || fail "subject does not match $1"; }
msg_lacks() { if git log -1 --format=%B | grep -qiF -- "$1"; then fail "message mentions '$1'"; fi; }
