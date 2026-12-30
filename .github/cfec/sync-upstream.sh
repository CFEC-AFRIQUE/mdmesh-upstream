#!/usr/bin/env bash
# Recopie chaque jour le code de MDMesh-app/MDMesh dans notre `main`, puis ses nouvelles versions.
#
# Le jeton automatique de GitHub Actions n'a jamais le droit de modifier `.github/workflows` : pousser les commits
# amont tels quels est refusé dès que l'amont touche un workflow. Le code est donc repris en un seul commit, nos
# workflows inchangés ; le commit amont repris est noté dans le message (« Amont: <sha> ») et sert de base ensuite.
# Un écart de workflow est signalé sans bloquer : il se reprend par une demande de fusion.
set -euo pipefail
AMONT=${AMONT:-https://github.com/MDMesh-app/MDMesh.git} W=.github/workflows
# Sans dépôt nommé, `gh` choisit le lien « upstream » ajouté plus bas : il lirait les versions de l'amont et n'en publierait aucune ici.
export GH_REPO=${GITHUB_REPOSITORY:?}

git config user.name cfec-sync-bot
git config user.email cfec-sync-bot@users.noreply.github.com
git remote get-url upstream >/dev/null 2>&1 || git remote add upstream "$AMONT"
git fetch -q upstream main --tags --no-recurse-submodules
u=$(git rev-parse upstream/main) code=0

# Dernier commit amont déjà repris : le plus récent entre l'ancêtre commun et la dernière reprise notée.
base=$(git merge-base HEAD "$u")
note=$(git log -1 --first-parent --format='%(trailers:key=Amont,valueonly)' --grep='^Amont: ' | tr -d '[:space:]')
if [ -n "$note" ] && git merge-base --is-ancestor "$base" "$note"; then base=$note; fi

avec_workflows() { # <arbre> <source des workflows> : le même arbre, avec les workflows de la source
  local i; i=$(mktemp -u)
  GIT_INDEX_FILE=$i git read-tree "$1" &&
    GIT_INDEX_FILE=$i git rm -rfq --cached --ignore-unmatch "$W" >/dev/null &&
    GIT_INDEX_FILE=$i git read-tree --prefix="$W/" "$2:$W" &&
    GIT_INDEX_FILE=$i git write-tree || { rm -f "$i"; return 1; }
  rm -f "$i"
}

if [ "$base" = "$u" ]; then
  echo "Déjà à jour avec MDMesh."
else
  arbre=$(avec_workflows 'HEAD^{tree}' "$base")
  nous=$(git commit-tree "$arbre" -p HEAD -m tmp)
  if sortie=$(git merge-tree --write-tree --merge-base="$base" "$nous" "$u"); then
    arbre=$(avec_workflows "$(head -1 <<<"$sortie")" HEAD)
    c=$(git commit-tree "$arbre" -p HEAD -m "chore(sync): code de MDMesh-app/MDMesh main" -m "Amont: $u")
    git push origin "$c:refs/heads/main"
    git reset -q --hard "$c"
    echo "Code amont repris jusqu'à ${u:0:12}."
  else
    echo "$sortie" | sed -n '2,40p'
    echo "::error::Conflit avec MDMesh ($(git rev-parse --short "$base")..$(git rev-parse --short "$u")) : à résoudre par une demande de fusion."
    code=1
  fi
fi

ecart=$(git diff --name-only HEAD "$u" -- "$W" ":!$W/sync-upstream.yml" | tr '\n' ' ')
[ -z "$ecart" ] || echo "::warning::Workflows différents de l'amont, à reprendre par une demande de fusion : $ecart"

# Une version publiée ici pour chaque version amont, de la plus ancienne à la plus récente (t2-native part de la dernière).
ici=$(git ls-remote --tags --refs origin | sed 's#.*refs/tags/##')
publiees=$(gh release list --limit 200 --json tagName --jq '.[].tagName')
for t in $(git tag -l 'v[0-9]*' --sort=v:refname); do
  if ! grep -qxF "$t" <<<"$ici" && ! git push -q origin "refs/tags/$t"; then
    echo "::warning::Étiquette $t non copiée : elle contient des workflows que ce jeton ne peut pas pousser."
    continue
  fi
  essai=(); [[ $t != *-* ]] || essai=(--prerelease) # une version candidate n'est jamais « la dernière »
  grep -qxF "$t" <<<"$publiees" || gh release create "$t" --verify-tag --title "$t" --notes "Repris de MDMesh-app/MDMesh." "${essai[@]}"
done
if ! gh release view --json tagName --jq .tagName; then
  echo "::error::Aucune version publiée dans $GH_REPO : t2-native ne peut pas démarrer."
  code=1
fi
exit $code
