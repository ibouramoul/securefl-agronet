# GUIDE — Déposer le code sur Zenodo (pour le DOI exigé par Sensors)

*Sensors* (MDPI) exige une **Data Availability Statement** avec un lien pérenne vers
le code. Zenodo fournit un **DOI** permanent, gratuitement, et s'intègre à GitHub.
Comptez ~30 minutes. Aucune compétence Git avancée requise.

---

## Voie A — GitHub + Zenodo (recommandée, DOI qui se met à jour)

### 1. Créer un compte GitHub (si vous n'en avez pas)
https://github.com/signup — gratuit.

### 2. Créer un dépôt
- Bouton **New repository**
- Nom : `securefl-agronet`
- **Public** (obligatoire pour que les reviewers y accèdent)
- Ne pas cocher "Add README" (vous en avez déjà un)
- **Create repository**

### 3. Envoyer votre code
Deux options :

**Option simple (interface web)** : sur la page du dépôt vide, cliquez
"uploading an existing file", glissez-déposez tout le contenu du dossier `sfa`
(SAUF les dossiers `.venv`, `data/plantvillage`, et les fichiers `.npz` — ils sont
trop lourds et exclus par `.gitignore`). Commit.

**Option ligne de commande** (dans `D:\IMAD\sfa`, avec Git installé) :
```powershell
git init
git add .
git commit -m "SecureFL-AgroNet: reproducibility package v1.0"
git branch -M main
git remote add origin https://github.com/VOTRE_NOM/securefl-agronet.git
git push -u origin main
```

### 4. Connecter Zenodo à GitHub
- Aller sur https://zenodo.org, se connecter **avec GitHub** (bouton "Log in with GitHub")
- Menu → **GitHub** → trouver `securefl-agronet` → basculer l'interrupteur sur **ON**

### 5. Créer une "release" GitHub (déclenche le DOI)
- Sur GitHub, page du dépôt → **Releases** → **Create a new release**
- Tag : `v1.0.0` — Titre : `SecureFL-AgroNet v1.0.0`
- **Publish release**

### 6. Récupérer le DOI
- Retour sur Zenodo → **Upload** : votre dépôt y apparaît avec un badge DOI
- Copiez le DOI (forme `10.5281/zenodo.XXXXXXX`)

---

## Voie B — Upload direct sur Zenodo (sans GitHub)

1. https://zenodo.org → **New upload**
2. Glisser le fichier `securefl-agronet-code.zip`
3. Remplir : Title, Authors, Description, License = MIT, Upload type = Software
   (le fichier `.zenodo.json` fourni contient déjà ces métadonnées à recopier)
4. **Publish** → un DOI est généré immédiatement

---

## 7. Insérer le DOI dans le manuscrit

Remplacez dans le manuscrit les trois occurrences de `[DOI Zenodo]` par votre DOI :

> **Data Availability Statement.** The PlantVillage dataset is publicly available at
> its official repository. The simulation code, seeds, and configuration files that
> reproduce all results in this paper are archived at
> **https://doi.org/10.5281/zenodo.XXXXXXX** and mirrored at
> **https://github.com/VOTRE_NOM/securefl-agronet**.

---

## Vérification avant de déposer

- [ ] Le dossier ne contient PAS `.venv`, `data/plantvillage`, ni les `.npz` (trop lourds)
- [ ] Les tests passent : `python -m pytest tests/ -q` → 13 passed
- [ ] Le README explique comment reproduire (il le fait déjà)
- [ ] La licence MIT est présente
