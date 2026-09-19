# Tester le backport R2 → Desktop

Branche `port/r2-backport` : 18 commits (Friend), 16 (Standard, dans
`D:\stemtube-desktop-app`). Rien n'est poussé sur GitHub.

`git switch main` revient à l'état d'avant, à tout moment.

---

## Lancer

Double-clique **`TEST backport (GPU).bat`** dans ce dossier.

Il emprunte le venv de l'app installée (torch cu124, CUDA actif sur la RTX 4050) et
isole les données dans `Documents\stemtube-test\data-friend` : ta bibliothèque de
production n'est pas touchée, donc **la liste démarre vide** — télécharge un morceau.

Ne lance pas en même temps l'application installée : même port.

---

## Le modèle 17 stems (fine) — GPU uniquement

Il est porté et visible dans le menu des modèles : **MVSep Mega (fine stems)**.

Sur ta RTX 4050 : **5,997 GiB au total, ~4,95 GiB libres**. Le seuil d'origine du
serveur était `>= 6 GiB total`, donc ta carte était rejetée **à 3 millièmes près**.
Remplacé par une vraie vérification :

- le modèle reste visible dès qu'un GPU CUDA est présent ;
- au lancement on regarde la mémoire **libre**, pas la totale ;
- si elle est trop juste mais que la carte suffit : libération du cache CUDA +
  déchargement de Whisper, puis nouvelle vérification ;
- si la carte ne peut physiquement pas : message d'excuse indiquant la VRAM
  disponible et requise, invitant à choisir un modèle inférieur ;
- un OOM en cours de route est reconnu et expliqué.

`GET /api/config/gpu-status` renvoie l'état pour que l'interface prévienne **avant**
de lancer.

Au premier lancement d'une extraction fine, **~1,5 Go de poids se téléchargent**
(htdemucs_6s, DrumSep, MVSep Mega). C'est normal et ça n'arrive qu'une fois.

⚠️ Sur 6 Go partagés avec Windows, c'est jouable mais serré (pic mesuré 3-4 Go).
Ferme les applications gourmandes en GPU avant l'essai.

## Dépendances : déjà installées

J'ai installé dans les deux venvs : `msaf` (avec `numpy<2` pour ne pas casser madmom),
`beartype`, `rotary_embedding_torch`, et `faster-whisper` côté Standard.
**Tu n'as aucune commande à passer.**

Vérifié : numpy reste en 1.26.4, madmom 0.17.dev0, torch 2.6.0+cu124 avec CUDA actif.

## (référence) pourquoi la structure ne marchait pas

`msaf` n'était installé dans aucun venv. La détection de structure avait **deux** causes,
pas une : le bug SciPy (corrigé par le backport) **et** la bibliothèque absente.

```
"%LOCALAPPDATA%\StemTube Desktop Friend\stemtube-backend-friend\venv\Scripts\python.exe" -m pip install "numpy<2" msaf
```

Le `numpy<2` est indispensable : sans lui pip installe numpy 2.4.6 et casse madmom
(compilé contre 1.26.4), donc la détection de beats.

Pour Standard, même commande avec
`%LOCALAPPDATA%\StemTube Desktop\stemtube-backend-standard\venv\Scripts\python.exe`,
plus `pip install faster-whisper` (absent de ce venv, sinon pas de paroles du tout).

---

## À tester, par ordre de risque

1. **Modèle 17 stems (fine)** — le plus gros changement. Choisis
   « MVSep Mega (fine stems) » à l'extraction. Premier lancement : ~1,5 Go de poids
   se téléchargent. Surveille la VRAM (`nvidia-smi`) : pic attendu 3-4 Go.
   Jamais exécuté de bout en bout ici, uniquement la logique de garde mémoire.
2. **Paroles** — extraire un morceau, « Regénérer les paroles ». Une liste LRCLIB doit
   apparaître avec des badges **L** (synchronisé) ou **T** (texte seul).
   Validé côté API seulement (Creep → 25 lignes, Get Lucky → 77), **jamais bout en bout
   sur un vrai fichier**. Bon cas limite : un morceau français à intro instrumentale.
3. **Boucle — le geste a changé** : c'est maintenant **Shift + glisser**. Un glissement
   simple ne crée plus de boucle, un clic simple déplace la lecture.
4. **Le son qui mourait** : jouer un morceau, déplacer la tête de lecture ~30 fois,
   boucle armée. Avant, le son finissait par s'arrêter jusqu'au rechargement.
5. **Structure** : sections étiquetées A, B, C…
6. Au fil de l'eau : scrub sur la règle, ZIP d'un morceau extrait lors d'une session
   **précédente** (c'est le cas qui renvoyait 404), popup paroles jusqu'à 3×,
   bouton ↻ de réextraction.

---

## Windows / Linux

Le code source est **commun aux deux OS** — ces commits s'appliquent donc aussi à Linux.
Seul l'empaquetage diffère (.exe Tauri/NSIS vs .deb/AppImage), et le backport n'y touche
pas. Les dépôts de release (exe, .deb, AppImage) ne sont pas concernés : on ne
reconstruira des binaires qu'après validation.

Le seul point qui demande un test Linux réel : le helper `_decode()` dans
`static/js/poc/audio.js`. WebKitGTK (le webview de l'AppImage) renvoie `undefined` sur la
forme promise de `decodeAudioData`. Il est préservé et appelé par le nouveau chargement
progressif (ligne 152), mais seul un lancement sous AppImage le confirmera.

**WSL2 n'a plus aucune distribution installée** sur cette machine (`wsl -l -v`), donc le
test Linux GPU n'est pas possible en l'état.

---

## Pousser, quand tu seras convaincu

```
git push -u origin port/r2-backport
```
