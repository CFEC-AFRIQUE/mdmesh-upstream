# Miroir amont — ne pas modifier ici

Ce depot est un miroir automatique de [MDMesh-app/MDMesh](https://github.com/MDMesh-app/MDMesh).
Il ne contient **aucune** personnalisation CFEC. Toutes les branches et tags
amont sont synchronises chaque jour par `.github/workflows/sync-upstream.yml`,
qui cree une Release GitHub ici pour chaque nouveau tag amont — ce qui
declenche a son tour le build de [cfec-afrique/mdmesh-cfec](https://github.com/cfec-afrique/mdmesh-cfec)
(le depot prive avec l'overlay CFEC).

Pour contribuer une modification generique (pas specifique a CFEC), ouvrir
une PR en amont, pas ici.
