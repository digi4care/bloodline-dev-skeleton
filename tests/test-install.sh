#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
installer="$repo_root/scripts/install.sh"
tmp_root=$(mktemp -d)
trap 'rm -rf "$tmp_root"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

assert_file() {
  [ -f "$1" ] || fail "expected file: $1"
}

assert_absent() {
  [ ! -e "$1" ] || fail "unexpected path: $1"
}

assert_contains() {
  grep -Fq -- "$2" "$1" || fail "expected '$2' in $1"
}

assert_not_contains() {
  if grep -Fq -- "$2" "$1"; then
    fail "unexpected '$2' in $1"
  fi
}

fixture="$tmp_root/source"
mkdir -p "$fixture/_bmad" "$fixture/_bmad-output" "$fixture/scripts" "$fixture/.devcontainer" "$fixture/.devcontainer-pq" "$fixture/.zed" "$fixture/src/bin"
cp -a "$repo_root/.devcontainer/." "$fixture/.devcontainer/"
cp -a "$repo_root/.zed/." "$fixture/.zed/"
cp -a "$repo_root/.devcontainer-pq/." "$fixture/.devcontainer-pq/"
cp "$repo_root/src/main.blood" "$fixture/src/"
cp "$repo_root/src/bin/pq_signing.blood" "$fixture/src/bin/"
cp "$repo_root/.gitignore" "$repo_root/README.md" "$repo_root/package.blood" "$repo_root/PQ-SIGNING-POC.md" "$fixture/"
printf 'private bmad fixture\n' > "$fixture/_bmad/config.toml"
printf 'private output fixture\n' > "$fixture/_bmad-output/notes.md"
printf 'agent rules must not ship\n' > "$fixture/AGENTS.md"
printf 'installer must not ship\n' > "$fixture/scripts/install.sh"
git -C "$fixture" init -q --initial-branch=main
git -C "$fixture" -c user.name='Installer Test' -c user.email='installer-test@example.invalid' add .
git -C "$fixture" -c user.name='Installer Test' -c user.email='installer-test@example.invalid' commit -qm fixture
source_url="file://$fixture"

# Install into an empty directory, deriving its identifier from the directory name.
default_target="$tmp_root/my-blood-project"
mkdir "$default_target"
(
  cd "$default_target"
  BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer"
)
assert_file "$default_target/src/main.blood"
assert_file "$default_target/package.blood"
assert_absent "$default_target/main.blood"
assert_file "$default_target/.devcontainer/devcontainer.json"
assert_file "$default_target/.zed/tasks.json"
assert_contains "$default_target/package.blood" 'name: "my_blood_project"'
assert_contains "$default_target/package.blood" 'entry: "my_blood_project.main"'
assert_contains "$default_target/src/main.blood" 'namespace my_blood_project'
assert_contains "$default_target/.devcontainer/devcontainer.json" 'Zed my_blood_project'
assert_contains "$default_target/.gitignore" '/my_blood_project'
git -C "$default_target" check-ignore -q --no-index my_blood_project || fail 'generated root binary is not ignored'
git -C "$default_target" check-ignore -q --no-index build/output || fail 'build directory is not ignored'
git -C "$default_target" check-ignore -q --no-index target/debug/bloodline || fail 'target directory is not ignored'
if git -C "$default_target" check-ignore -q --no-index src/main.blood; then
  fail 'Blood source file is ignored'
fi
assert_absent "$default_target/_bmad"
assert_absent "$default_target/_bmad-output"
assert_absent "$default_target/AGENTS.md"
assert_absent "$default_target/scripts"
assert_absent "$default_target/.devcontainer-pq"
assert_absent "$default_target/src/bin"
assert_absent "$default_target/pq_signing.blood"
assert_absent "$default_target/PQ-SIGNING-POC.md"
[ "$(git -C "$default_target" branch --show-current)" = main ] || fail 'fresh install branch is not main'
[ -z "$(git -C "$default_target" remote)" ] || fail 'source remote leaked into installed repository'

# An explicit name is normalized and rendered consistently.
custom_target="$tmp_root/empty-target"
mkdir "$custom_target"
(
  cd "$custom_target"
  BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer" 'Demo App'
)
assert_contains "$custom_target/package.blood" 'name: "demo_app"'
assert_contains "$custom_target/src/main.blood" 'namespace demo_app'

# Reserved Blood keywords are normalized to compilable project identifiers.
for keyword in namespace priv fn struct enum const test requires ensures mut move let if else match loop for recur continue while return break region self true false; do
  keyword_target="$tmp_root/keyword-$keyword"
  expected_name="blood_$keyword"
  mkdir "$keyword_target"
  (
    cd "$keyword_target"
    BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer" "$keyword"
  )
  assert_contains "$keyword_target/package.blood" "name: \"$expected_name\""
  assert_contains "$keyword_target/package.blood" "entry: \"$expected_name.main\""
  assert_contains "$keyword_target/src/main.blood" "namespace $expected_name"
done
keyword_target="$tmp_root/keyword-test"
if command -v blood >/dev/null 2>&1; then
  (cd "$keyword_target" && blood run) >/dev/null || fail 'installer produced an un-runnable project for a reserved keyword.'
fi

# A non-empty destination is not modified.
nonempty_target="$tmp_root/nonempty"
mkdir "$nonempty_target"
printf 'keep me\n' > "$nonempty_target/keep.txt"
if (cd "$nonempty_target" && BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer") >/dev/null 2>&1; then
  fail 'installer accepted a non-empty destination'
fi
assert_file "$nonempty_target/keep.txt"
assert_absent "$nonempty_target/package.blood"

# A destination nested in a different repository is refused.
parent_repo="$tmp_root/parent-repo"
mkdir -p "$parent_repo/nested"
git -C "$parent_repo" init -q --initial-branch=main
if (cd "$parent_repo/nested" && BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer") >/dev/null 2>&1; then
  fail 'installer accepted a destination nested in another repository'
fi
assert_absent "$parent_repo/nested/package.blood"
assert_absent "$parent_repo/nested/.git"

# An already initialized empty repository keeps its existing branch.
existing_git_target="$tmp_root/existing-git"
mkdir "$existing_git_target"
git -C "$existing_git_target" init -q --initial-branch=keep-me
(
  cd "$existing_git_target"
  BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer"
)
[ "$(git -C "$existing_git_target" branch --show-current)" = keep-me ] || fail 'installer changed an existing Git branch'

# Invalid names fail before any files are written.
invalid_name_target="$tmp_root/invalid-name"
mkdir "$invalid_name_target"
if (cd "$invalid_name_target" && BLOODLINE_SKELETON_SOURCE_URL="$source_url" "$installer" '!!!') >/dev/null 2>&1; then
  fail 'installer accepted a name with no valid identifier characters'
fi
assert_absent "$invalid_name_target/package.blood"

# Source validation failure leaves an empty destination untouched.
incomplete_source="$tmp_root/incomplete-source"
mkdir "$incomplete_source"
printf 'not a skeleton\\n' > "$incomplete_source/README.md"
git -C "$incomplete_source" init -q --initial-branch=main
git -C "$incomplete_source" -c user.name='Installer Test' -c user.email='installer-test@example.invalid' add README.md
git -C "$incomplete_source" -c user.name='Installer Test' -c user.email='installer-test@example.invalid' commit -qm incomplete
validation_target="$tmp_root/validation-failure"
mkdir "$validation_target"
if (cd "$validation_target" && BLOODLINE_SKELETON_SOURCE_URL="file://$incomplete_source" "$installer") >/dev/null 2>&1; then
  fail 'installer accepted an incomplete source'
fi
shopt -s dotglob nullglob
validation_entries=( "$validation_target"/* )
shopt -u dotglob nullglob
[ "${#validation_entries[@]}" -eq 0 ] || fail 'source validation failure wrote into the destination'

# Fetch failure leaves an empty destination untouched.
failure_target="$tmp_root/fetch-failure"
mkdir "$failure_target"
if (cd "$failure_target" && BLOODLINE_SKELETON_SOURCE_URL="$tmp_root/no-such-repository" "$installer") >/dev/null 2>&1; then
  fail 'installer accepted an invalid source'
fi
shopt -s dotglob nullglob
failure_entries=( "$failure_target"/* )
shopt -u dotglob nullglob
[ "${#failure_entries[@]}" -eq 0 ] || fail 'fetch failure wrote into the destination'

printf 'PASS: installer behavior\n'
