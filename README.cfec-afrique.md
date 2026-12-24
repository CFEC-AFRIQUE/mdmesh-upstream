# Miroir amont — ne pas modifier ici

Ce depot est un miroir automatique de [MDMesh-app/MDMesh](https://github.com/MDMesh-app/MDMesh).
Il ne contient **aucune** personnalisation CFEC du produit. Chaque jour,
`.github/workflows/sync-upstream.yml` reprend le code du `main` amont en un seul commit
(« Amont: <sha> » dans le message) et publie ici une version pour chaque version amont.

Le jeton de GitHub Actions ne peut pas modifier `.github/workflows` : les changements de
workflow de l'amont sont signalés par un avertissement et repris par une demande de fusion.

[cfec-afrique/mdmesh-cfec](https://github.com/cfec-afrique/mdmesh-cfec), le dépôt privé, épingle
sa propre version amont dans `console/Dockerfile` : une panne de ce miroir ne la touche pas.

Pour contribuer une modification generique (pas specifique a CFEC), ouvrir
une PR en amont, pas ici.
