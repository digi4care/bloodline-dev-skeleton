#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s [PROJECT_NAME]\n' "${0##*/}" >&2
}

fail() {
  printf 'install-blood-skeleton: %s\n' "$1" >&2
  exit "${2:-1}"
}

if [ "$#" -gt 1 ]; then
  usage
  exit 2
fi

if ! command -v git >/dev/null 2>&1; then
  fail 'git is required.'
fi

# The installer works in the current directory and never overwrites existing files.
destination=$(pwd -P)
shopt -s dotglob nullglob
destination_entries=( "$destination"/* )
shopt -u dotglob nullglob
for existing_entry in "${destination_entries[@]}"; do
  [ "${existing_entry##*/}" = .git ] && continue
  fail "target directory must be empty (found ${existing_entry##*/})."
done

if [ -e "$destination/.git" ]; then
  git_root=$(git -C "$destination" rev-parse --show-toplevel 2>/dev/null) || fail 'the existing .git entry is not a valid Git repository.'
  [ "$git_root" = "$destination" ] || fail 'the existing Git repository does not have this directory as its root.'
  initialize_git=false
else
  if git_root=$(git -C "$destination" rev-parse --show-toplevel 2>/dev/null); then
    fail "target is nested inside Git repository $git_root; choose a separate directory."
  fi
  initialize_git=true
fi

raw_name=${1:-${destination##*/}}
project_name=$(printf '%s' "$raw_name" | LC_ALL=C tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9_]+/_/g; s/_+/_/g; s/^_//; s/_$//')
[ -n "$project_name" ] || fail 'project name must contain at least one ASCII letter or digit.'
case "$project_name" in
  [0-9]*) project_name="blood_$project_name" ;;
esac
case "$project_name" in
  con|prn|aux|nul|com[1-9]|lpt[1-9]) project_name="blood_$project_name" ;;
esac
case "$project_name" in
  namespace|priv|fn|struct|enum|const|test|requires|ensures|mut|move|let|if|else|\
  match|loop|for|recur|continue|while|return|break|region|self|true|false)
    project_name="blood_$project_name"
    ;;
esac
[ "${#project_name}" -le 128 ] || fail 'normalized project name must be at most 128 characters.'

source_url=${BLOODLINE_SKELETON_SOURCE_URL:-https://github.com/digi4care/bloodline-dev-skeleton.git}
tmp_root=$(mktemp -d) || fail 'could not create a temporary directory.'
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT
source_dir="$tmp_root/source"
rendered_dir="$tmp_root/rendered"

if ! git clone --quiet --depth 1 --single-branch --branch main --sparse "$source_url" "$source_dir"; then
  fail "could not fetch the skeleton from $source_url."
fi
if ! git -C "$source_dir" sparse-checkout set .devcontainer .zed src; then
  fail 'could not select the skeleton files from the source repository.'
fi

for path in .devcontainer/devcontainer.json .zed/settings.json .zed/tasks.json .gitignore README.md src/main.blood package.blood; do
  [ -e "$source_dir/$path" ] || fail "source skeleton is missing $path."
done
grep -Fq 'name: "bloodline"' "$source_dir/package.blood" || fail 'source package name is not the expected template value.'
grep -Fq 'entry: "bloodline.main"' "$source_dir/package.blood" || fail 'source package entry is not the expected template value.'
grep -Fq 'namespace bloodline' "$source_dir/src/main.blood" || fail 'source namespace is not the expected template value.'
grep -Fq '"name": "Zed BloodLine"' "$source_dir/.devcontainer/devcontainer.json" || fail 'source container name is not the expected template value.'
grep -Fxq '/bloodline' "$source_dir/.gitignore" || fail 'source ignore rules are missing the root binary template entry.'

mkdir -p "$rendered_dir/.devcontainer" "$rendered_dir/.zed" "$rendered_dir/src"
cp -a "$source_dir/.devcontainer/." "$rendered_dir/.devcontainer/"
cp -a "$source_dir/.zed/." "$rendered_dir/.zed/"
cp "$source_dir/README.md" "$source_dir/package.blood" "$rendered_dir/"
cp "$source_dir/src/main.blood" "$rendered_dir/src/"
sed "s|^/bloodline$|/$project_name|" "$source_dir/.gitignore" > "$rendered_dir/.gitignore"
sed "s/bloodline/$project_name/g" "$source_dir/package.blood" > "$rendered_dir/package.blood.tmp"
mv "$rendered_dir/package.blood.tmp" "$rendered_dir/package.blood"
sed "s/^namespace bloodline$/namespace $project_name/" "$source_dir/src/main.blood" > "$rendered_dir/src/main.blood.tmp"
mv "$rendered_dir/src/main.blood.tmp" "$rendered_dir/src/main.blood"
sed "s/\"name\": \"Zed BloodLine\"/\"name\": \"Zed $project_name\"/" "$source_dir/.devcontainer/devcontainer.json" > "$rendered_dir/.devcontainer/devcontainer.json.tmp"
mv "$rendered_dir/.devcontainer/devcontainer.json.tmp" "$rendered_dir/.devcontainer/devcontainer.json"

# Validate rendering before touching the destination.
grep -Fq "name: \"$project_name\"" "$rendered_dir/package.blood" || fail 'could not render the package name.'
grep -Fq "entry: \"$project_name.main\"" "$rendered_dir/package.blood" || fail 'could not render the package entry.'
grep -Fxq "namespace $project_name" "$rendered_dir/src/main.blood" || fail 'could not render the Blood namespace.'
grep -Fq "\"name\": \"Zed $project_name\"" "$rendered_dir/.devcontainer/devcontainer.json" || fail 'could not render the Dev Container name.'
grep -Fxq "/$project_name" "$rendered_dir/.gitignore" || fail 'could not render the root binary ignore entry.'

cp -a "$rendered_dir/." "$destination/"
if [ "$initialize_git" = true ]; then
  git -C "$destination" init --quiet
  git -C "$destination" symbolic-ref HEAD refs/heads/main
fi

printf 'Installed Blood skeleton as %s in %s\n' "$project_name" "$destination"
if [ "$initialize_git" = true ]; then
  printf 'Initialized a fresh Git repository on branch main. No files were committed.\n'
fi
