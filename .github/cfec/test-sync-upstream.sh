#!/usr/bin/env bash
# Essai hors ligne de sync-upstream.sh : un faux GitHub qui refuse, comme le vrai, tout commit changeant un workflow.
set -euo pipefail
S=$(cd "$(dirname "$0")" && pwd)/sync-upstream.sh T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; cd "$T"
export GIT_AUTHOR_NAME=e GIT_AUTHOR_EMAIL=e@e GIT_COMMITTER_NAME=e GIT_COMMITTER_EMAIL=e@e GIT_CONFIG_GLOBAL=/dev/null AMONT=$T/amont PATH=$T/bin:$PATH GITHUB_REPOSITORY=essai/nous
W=.github/workflows; ok=0
v() { if eval "$2"; then ok=$((ok + 1)); echo "OK    $1"; else echo "ÉCHEC $1"; cat "$T/log"; exit 1; fi; }
mkdir bin; cat > bin/gh <<'G'
#!/usr/bin/env bash
T=$(dirname "$0")/..; R=$T/versions; touch "$R"
# Comme le vrai : sans dépôt nommé, le lien « upstream » l'emporte sur « origin ».
[ -n "${GH_REPO:-}" ] || ! git remote get-url upstream >/dev/null 2>&1 || { R=$T/amont-versions; git -C "$T/amont" tag > "$R"; }
case "$1 $2" in
  "release list") cut -d' ' -f1 "$R" ;;
  "release create") case " $* " in *" --prerelease "*) echo "$3 essai" ;; *) echo "$3" ;; esac >> "$R" ;;
  "release view") l=$(grep -v ' essai$' "$R" | tail -1); [ -n "$l" ] || { echo "release not found" >&2; exit 1; }; echo "$l" ;;
esac
G
chmod +x bin/gh
git init -q -b main amont; cd amont; mkdir -p $W; echo a > code; printf '1\n2\n3\n' > f; echo t2 > $W/t2.yml; git add .; git commit -qm un; git tag v0.6.9; cd ..
git clone -q --bare amont github; git clone -q github nous 2>/dev/null; cd nous; echo s > $W/sync-upstream.yml; echo lisez > LISEZ; git add .; git commit -qm cfec; git push -q origin main; cd ..
cat > github/hooks/pre-receive <<'H'
#!/usr/bin/env bash
while read -r a b r; do
  for c in $(git rev-list "$b" --not --all); do
    if git diff-tree -m --root --no-commit-id --name-only -r "$c" | grep -q '^.github/workflows/'; then echo "refusing to allow a GitHub App to create or update workflow"; exit 1; fi
  done
done
H
chmod +x github/hooks/pre-receive
lance() { rm -rf run; git clone -q github run; (cd run && bash "$S") > "$T/log" 2>&1 || { r=$?; [ "${1:-}" = echec ] || cat "$T/log"; return $r; }; }
am() { (cd amont && eval "$1" && git add -A && git commit -qm "$2"); }
gh_() { git -C github "$@"; }

lance; v "rien de nouveau : aucun commit, version publiée" 'grep -q "Déjà à jour" log && grep -qx v0.6.9 versions && [ $(gh_ rev-list --count main) = 2 ]'
am 'echo b > code' deux; lance; v "code repris" '[ "$(gh_ show main:code)" = b ] && gh_ log -1 --format=%B main | grep -q "^Amont: "'
am 'echo b2 > code2' deux-bis; (cd amont; git tag v0.7.0-rc.1); lance; v "version candidate publiée comme essai, jamais la dernière" 'grep -qx "v0.7.0-rc.1 essai" versions && [ "$(tail -1 log)" = v0.6.9 ]'
am "echo t2bis > $W/t2.yml; echo n > $W/neuf.yml; echo c > code" trois; (cd amont; git tag v0.6.10)
lance; v "workflow amont changé : code repris, workflows intacts, écart signalé" '[ "$(gh_ show main:code)" = c ] && [ "$(gh_ show main:$W/t2.yml)" = t2 ] && ! gh_ cat-file -e main:$W/neuf.yml 2>/dev/null && grep -q "::warning::Workflows différents" log'
v "étiquette refusée : avertissement, pas d'échec" 'grep -q "::warning::Étiquette v0.6.10" log'
lance; v "second passage : rien à refaire" 'grep -q "Déjà à jour" log && [ $(gh_ rev-list --count main) = 5 ]'
am "echo t2ter > $W/t2.yml; echo d > code" quatre; lance; v "nouveau changement du même workflow : pas de conflit" '[ "$(gh_ show main:code)" = d ] && [ "$(gh_ show main:LISEZ)" = lisez ]'
rm -rf nous; git clone -q github nous; (cd nous; printf '1\nnous\n3\n' > f; git commit -qam local; git push -q origin main); am "printf '1\namont\n3\n' > f" cinq
avant=$(gh_ rev-parse main); if lance echec; then r=0; else r=1; fi; v "vrai conflit : échec clair, main intact" '[ $r = 1 ] && grep -q "::error::Conflit" log && [ $(gh_ rev-parse main) = $avant ]'
echo "$ok contrôles réussis"
