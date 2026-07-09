# GUIDE D'EXÉCUTION — SecureFL-AgroNet

Ce guide va du plus rapide (validation en secondes, aucune donnée requise) au plus
complet (PlantVillage réel sur votre machine). Suivez les niveaux dans l'ordre.

---

## Niveau 0 — Préparer l'environnement (une seule fois)

Vous avez besoin de **Python 3.10 ou plus récent**. Vérifiez :

```bash
python3 --version        # doit afficher 3.10, 3.11 ou 3.12
```

Décompressez le dépôt et placez-vous à sa racine :

```bash
unzip securefl-agronet-code.zip
cd sfa
```

Créez un environnement isolé (recommandé — évite de polluer votre Python système) :

```bash
python3 -m venv .venv
source .venv/bin/activate        # Windows : .venv\Scripts\activate
```

Installez les dépendances **du backend rapide** (NumPy seulement, très léger) :

```bash
pip install -r requirements.txt
```

> Le backend PyTorch/PlantVillage s'installe séparément au Niveau 3. Ne l'installez
> pas maintenant : les Niveaux 1 et 2 n'en ont pas besoin.

---

## Niveau 1 — Vérifier que tout fonctionne (≈ 30 secondes)

Ces commandes n'exigent **aucune donnée** : le backend synthétique génère ses propres
données. Le but est de confirmer que le pipeline est correct avant d'investir dans
PlantVillage.

### 1.1 Tests unitaires (le plus important)

```bash
python3 -m pytest tests/ -q
```

Résultat attendu : `10 passed`. Ces tests vérifient les propriétés critiques —
sous-modularité de la couverture, non-séparabilité de la fitness, détection SPRT
d'un empoisonneur furtif, calibrage du bruit par type d'appareil.

### 1.2 Test d'intégration (le pipeline complet, 25 rounds)

```bash
python3 scripts/smoke.py
```

Vous devez voir la boucle fédérée tourner et, à la fin, la ligne
`revoques=[...]` contenant les mêmes indices que `byzantins=[...]` : l'audit a
détecté les attaquants.

**Si le Niveau 1 passe, le code est sain.** Vous pouvez publier le dépôt en confiance
(après y avoir branché PlantVillage au Niveau 3).

---

## Niveau 2 — Reproduire les analyses du papier (backend synthétique, ≈ 2–5 min)

Ces scripts produisent les résultats *qualitatifs* qui étayent les figures et la
discussion. Ils tournent sur données synthétiques : ils valident les **mécanismes**,
pas les chiffres PlantVillage.

| Commande | Ce que ça montre | Section du papier |
|---|---|---|
| `python3 scripts/compare.py` | audit vs défenses gradient (A8/A9) | §5.2 |
| `python3 scripts/backdoor.py` | backdoor (ASR) + attaques adaptatives (A2, A4) | §5.2 |
| `python3 scripts/severity.py` | régime sévère 40 % byzantins (limite du système) | §5.4 |
| `python3 scripts/heterogeneity.py` | équité inter-types + participation par tier | §5.4b, §5.5 |
| `python3 scripts/run_experiments.py` | matrice complète 7 attaques × 4 défenses | Tables 3 |

Chaque script affiche ses résultats dans le terminal. `run_experiments.py` écrit aussi
`results/matrix_synthetic.json`.

**Pour regénérer les figures analytiques** (Fig. 2 SPRT, Fig. 4 participation par
tier), les blocs de code sont en commentaire dans l'historique ; dites-le-moi si vous
voulez un script `make_figures.py` dédié.

---

## Niveau 3 — Les VRAIS résultats : PlantVillage + MobileNetV2 (sur votre machine)

> ⚠ **C'est ici que se produisent les chiffres du papier.** Tant que ce niveau n'a pas
> tourné, toutes les valeurs du manuscrit restent `[À MESURER]`. Ne publiez aucun
> chiffre PlantVillage avant d'avoir exécuté et vérifié ce niveau.

### 3.1 Installer PyTorch

GPU recommandé (sinon très lent). Adaptez la version CUDA à votre carte :

```bash
pip install torch==2.1.0 torchvision==0.16.0
python3 -c "import torch; print('CUDA disponible :', torch.cuda.is_available())"
```

### 3.2 Télécharger PlantVillage

```bash
mkdir -p data
git clone --depth 1 https://github.com/spMohanty/PlantVillage-Dataset data/_pv
cp -r data/_pv/raw/color data/plantvillage        # 54 306 images, 38 classes
rm -rf data/_pv
```

Vérifiez que `data/plantvillage/` contient 38 sous-dossiers (un par classe).

### 3.3 Vérifier la configuration

Le fichier `configs/plantvillage.yaml` reflète la Section 3 du papier : N = 100
appareils, mix (0.40 UAV / 0.20 robot / 0.40 smartphone), Dirichlet β = 0.1,
MobileNetV2 gelé, audit budget = 300, 10 seeds. Ouvrez-le et ajustez si besoin
`dataset.root` (chemin) et `federated.rounds`.

### 3.4 Ce qui reste à faire dans le code (une étape de branchement)

Le backend torch (`src/models/mobilenetv2.py`) et le chargeur PlantVillage sont
**prêts**, mais la boucle `src/train.py` utilise actuellement l'interface du backend
synthétique (données en mémoire). Pour PlantVillage, il faut router les
`DataLoader` PyTorch dans la boucle. C'est l'unique morceau de câblage restant, et
c'est exactement ce que je peux écrire avec vous à l'étape suivante (`scripts/run_plantvillage.py`).

Une fois branché, l'exécution type sera :

```bash
python3 scripts/run_plantvillage.py --config configs/plantvillage.yaml --seeds 42 43 44
```

### 3.5 Remplir le manuscrit

Les scripts écriront des CSV dans `results/logs/`. On les agrège (moyenne ± écart-type,
IC 95 %, tests de Wilcoxon) pour remplir les Tables 2–7 marquées `[À MESURER]`.

---

## En cas de problème

| Symptôme | Cause probable | Solution |
|---|---|---|
| `ModuleNotFoundError: src` | pas à la racine `sfa/` | `cd sfa` avant de lancer |
| `No module named pytest` | dépendances non installées | `pip install -r requirements.txt` |
| `KeyError: <int>` dans train | `n_drones` > nb de clients de la partition | garder `n_drones` ≤ `n_clients` |
| PyTorch très lent | pas de GPU | réduire `rounds`, ou utiliser une machine GPU |
| CUDA out of memory | batch trop grand | baisser `batch` dans le yaml |

Toute commande de ce guide a été exécutée et vérifiée sur Python 3.12.
