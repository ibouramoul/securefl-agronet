# SecureFL-AgroNet — package de reproductibilité

Implémentation de l'**Algorithme 1** (audit expert + sélection couverture + agrégation ancrée)
pour l'apprentissage fédéré semi-supervisé de détection de maladies des plantes par drones.

## ⚠ Statut
- Le **backend `synthetic`** (NumPy) exécute l'Algorithme 1 de bout en bout en quelques
  secondes. Il valide **la correction du pipeline**, pas les résultats du papier.
- Le **backend `torch`** (MobileNetV2 + PlantVillage) doit être exécuté sur votre machine.
  **Aucun chiffre du papier ne doit être écrit avant cette exécution.**

## Installation
```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
```

## Exécution
```bash
python scripts/smoke.py       # test d'intégration (25 rounds)
python scripts/compare.py     # A8/A9 : audit vs défenses gradient
python scripts/backdoor.py    # A7 : ASR ; A2/A4 : attaques adaptatives
python -m pytest tests/ -q    # tests unitaires
```

## Architecture
```
src/fleet.py               flotte HETEROGENE 3 tiers (UAV/robot/smartphone), couverture + bruit par type
src/pseudo_label.py        seuil τ_t adaptatif, class-balanced (correctif D4)
src/audit.py               AUDIT EXPERT + SPRT de Wald + révocation   ← contribution C1
src/selection/fitness.py   F(S) = modulaire + couverture − max latence (correctif D2)
src/selection/solvers.py   topk | greedy (1-1/e) | GWO | PSO | random
src/security/aggregate.py  ancrage Δ₀ (FLTrust-like) + Multi-Krum pondéré (correctif M4)
src/security/attacks.py    A1–A9 (dont ALIE, min-max, tête-seule, cosinus-contraint)
src/train.py               Algorithme 1
```

## Correctifs implémentés (vs pseudo-algorithme initial)
| ID | Défaut | Correctif |
|----|--------|-----------|
| D1 | `A_i` calculée sur pseudo-labels (circulaire) | `A_i`, `L_i` évaluées sur les données **vérifiées** |
| D2 | fitness séparable ⟹ GWO inutile | terme de **couverture** + pénalité **max**-latence |
| D3 | « FedAvg ou Krum » | ancrage Δ₀ + **Multi-Krum** pondéré |
| D4 | τ = 0,8 fixe | τ_t planifié, seuils par classe |
| D5 | signe de Δ ambigu | Δ = delta de **poids** ; `w ← w + η·Agg` |
| D6 | plateau non défini | `D_val` + patience + `min_delta` |
| D7 | budget expert non modélisé | budget `B`, allocation exploration/exploitation |

Licence MIT.


## Scripts (backend CPU PlantVillage)

| Commande | Produit |
|----------|---------|
| `python scripts/run_plantvillage.py --config configs/plantvillage_cpu.yaml --seeds 42 43 44` | résultats du système proposé |
| `python scripts/run_plantvillage_comparison.py ...` | Table de comparaison des défenses (central) |
| `python scripts/run_plantvillage_ablation.py ...` | étude d'ablation (chaque composant) |
| `python scripts/run_plantvillage_extra.py ...` | Table 2 + courbe détection/budget |

Sous Windows, les fichiers `.bat` correspondants (`run_*_cpu.bat`) automatisent tout.

## Dépôt / DOI
Voir `GUIDE_ZENODO.md` pour archiver ce code et obtenir un DOI (requis par Sensors).
