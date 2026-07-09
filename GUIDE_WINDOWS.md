# GUIDE D'EXÉCUTION — Windows

> **Dossier de travail : `D:\IMAD\sfa`**
> Les scripts `.bat` sont configurés pour ce chemin exact. Placez le dossier `sfa`
> dans `D:\IMAD\` (donc `D:\IMAD\sfa\` doit contenir `requirements.txt`, `src\`,
> les scripts `.bat`...). Vous pouvez alors lancer les `.bat` par double-clic depuis
> n'importe où : ils se replacent automatiquement dans `D:\IMAD\sfa`.
>
> Si vous voulez un AUTRE dossier, ouvrez chaque `.bat` avec le Bloc-notes et changez
> la ligne `set PROJDIR=D:\IMAD\sfa`.


Version Windows du guide, avec scripts automatiques. **Vous avez Python 3.14** :
il fait tourner les Niveaux 1 et 2 parfaitement. Pour PlantVillage (Niveau 3), il
faudra Python 3.12 en plus — le script s'en charge (voir plus bas).

Sur Windows, la commande Python est **`python`** ou **`py`**, jamais `python3`.
L'antislash `\` remplace le slash `/` dans les chemins.

---

## Méthode automatique (recommandée) — trois double-clics

Tout est automatisé par trois fichiers `.bat`. Placez-vous dans le dossier `sfa`
décompressé, puis :

### 1. Installer
Double-cliquez **`setup_windows.bat`** (ou lancez-le dans PowerShell).
Il détecte Python, crée l'environnement `.venv`, installe NumPy & co.

### 2. Vérifier + analyses
Double-cliquez **`run_tests.bat`**.
Il lance les tests (attendu : `10 passed`), le test d'intégration, puis les quatre
analyses du papier. Tous les résultats s'affichent dans la fenêtre.

### 3. PlantVillage (plus tard, pour les vrais chiffres)
Double-cliquez **`setup_plantvillage_windows.bat`**.
Il cherche un Python 3.10–3.12, crée un second environnement `.venv-torch`, installe
PyTorch, et vous indique comment récupérer le jeu de données.

> Si vous préférez tout taper à la main, la méthode manuelle est ci-dessous.

---

## Méthode manuelle (si vous préférez le terminal)

### Niveau 0 — Préparer (une fois)

Ouvrez un terminal PowerShell **dans le dossier `sfa`** (dans l'Explorateur :
clic droit dans le dossier → « Ouvrir dans le terminal »). Puis :

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
```

Après `activate`, vous devez voir `(.venv)` au début de la ligne. Si PowerShell refuse
d'activer avec une erreur de « execution policy », lancez une fois :

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

puis réessayez `.venv\Scripts\activate`.

### Niveau 1 — Vérifier (~30 s)

```powershell
python -m pytest tests\ -q
python scripts\smoke.py
```

Attendu : `10 passed`, puis une boucle où `revoques` = `byzantins`.

### Niveau 2 — Analyses (~2–5 min)

```powershell
python scripts\compare.py
python scripts\heterogeneity.py
python scripts\severity.py
python scripts\run_experiments.py
```

### Niveau 3 — PlantVillage (Python 3.12 requis)

**Python 3.14 ne convient pas ici** : PyTorch ne le supporte pas encore. Installez
Python 3.12 (il cohabite avec 3.14) depuis
https://www.python.org/downloads/release/python-3128/ en cochant « Add python.exe to
PATH ». Puis :

```powershell
py -3.12 -m venv .venv-torch
.venv-torch\Scripts\activate
pip install -r requirements.txt
pip install torch==2.1.0 torchvision==0.16.0
python -c "import torch; print(torch.__version__, torch.cuda.is_available())"
```

Jeu de données : téléchargez le ZIP depuis
https://github.com/spMohanty/PlantVillage-Dataset (bouton vert « Code » → « Download
ZIP »), décompressez, et copiez le dossier `raw\color` vers `data\plantvillage`
(38 sous-dossiers attendus).

Puis lancez l'entraînement PlantVillage :

```powershell
python scripts\run_plantvillage.py --quick     # test rapide (2 classes, 3 rounds)
python scripts\run_plantvillage.py --config configs\plantvillage.yaml --seeds 42 43 44
```

Les résultats s'écrivent dans `results\logs\plantvillage_seed*.json`. Ce sont **les
vrais chiffres du papier** — ceux qui remplaceront les `[À MESURER]`.

---

## En cas de problème (Windows)

| Symptôme | Solution |
|---|---|
| `python n'est pas reconnu` | utilisez `py` à la place, ou réinstallez Python en cochant « Add to PATH » |
| `activate` refusé (execution policy) | `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` puis réessayez |
| `ModuleNotFoundError: src` | vous n'êtes pas dans le dossier `sfa` ; faites `cd` vers ce dossier |
| `No module named pytest` | l'environnement n'est pas activé ; refaites `.venv\Scripts\activate` |
| `pip install torch` échoue | vous êtes en Python 3.13/3.14 ; créez `.venv-torch` avec `py -3.12` |
| Les `.bat` se ferment trop vite | lancez-les depuis PowerShell pour voir les messages |

---

## Résumé express

```
setup_windows.bat        →  installe tout (Niveau 0)
run_tests.bat            →  vérifie + analyses (Niveaux 1-2)
setup_plantvillage_windows.bat  →  prépare PlantVillage (Niveau 3)
```

Rappel : **tant que le Niveau 3 n'a pas tourné, les chiffres PlantVillage du
manuscrit restent `[À MESURER]`.** Les Niveaux 1-2 valident les mécanismes ; le
Niveau 3 produit les résultats publiables.
