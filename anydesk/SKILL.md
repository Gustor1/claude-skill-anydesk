---
name: anydesk
description: Lance AnyDesk sur ce PC et donne l'ID (et un mot de passe neuf si possible) pour s'y connecter à distance depuis un téléphone. À utiliser seulement quand l'utilisateur tape /anydesk.
disable-model-invocation: true
argument-hint: "[on | off | status | new-password]"
---

# /anydesk : ouvrir l'accès AnyDesk à distance

L'utilisateur n'est PAS devant le PC. Il pilote cette session depuis son téléphone
(Remote Control) et veut se connecter au PC avec AnyDesk. Personne ne peut cliquer
sur « Accepter » devant l'écran : la connexion doit marcher seule (accès sans surveillance).

Argument reçu : `$ARGUMENTS` (vide = `on`).

## 1. Choisir le script selon l'OS

Le dossier de ce skill contient `scripts/anydesk.ps1` (Windows) et `scripts/anydesk.sh`
(macOS / Linux). Le skill est installé dans `~/.claude/skills/anydesk/`
(ou `.claude/skills/anydesk/` dans le projet : prends celui qui existe).

- **Windows** (lance-le avec PowerShell, même si ton shell est Git Bash) :
  ```
  powershell -NoProfile -ExecutionPolicy Bypass -File "$HOME/.claude/skills/anydesk/scripts/anydesk.ps1" <action>
  ```
- **macOS / Linux** :
  ```
  bash "$HOME/.claude/skills/anydesk/scripts/anydesk.sh" <action>
  ```

Actions :
| Argument | Action du script |
|---|---|
| `on` (défaut) | démarre AnyDesk s'il ne tourne pas, attend qu'il soit en ligne, affiche l'ID |
| `new-password` | comme `on`, et définit en plus un mot de passe aléatoire neuf pour l'accès sans surveillance (droits admin requis) |
| `off` | change le mot de passe si possible (l'ancien ne marche plus), puis ferme AnyDesk. Sous Windows avec AnyDesk installé, ferme seulement la fenêtre et laisse le service tourner (`STATUS=window_closed`) : dis-lui que le PC reste joignable avec son mot de passe d'accès sans surveillance |
| `status` | affiche l'ID et l'état en ligne/hors ligne, sans rien changer |

Le script n'est pas interactif et se termine tout seul. Il affiche des lignes `CLE=valeur` :
`ID=`, `STATUS=`, `PASSWORD=`, `UNATTENDED=`, `NOTE=`, `ERROR=`.

## 2. Répondre à l'utilisateur (sur téléphone : court et lisible)

Si ça marche, réponds par exemple :

> ✅ AnyDesk est en ligne
> **ID : 123 456 789**
> Mot de passe : `Xk7pQ2mR9vLa` *(ou : ton mot de passe d'accès sans surveillance habituel)*
> Ouvre AnyDesk sur ton tel, tape l'ID, puis le mot de passe.
> Quand tu as fini, tape `/anydesk off`.

- Affiche l'ID par groupes de 3 chiffres pour qu'il soit facile à recopier.
- Ne donne un mot de passe que si le script en a affiché un (`PASSWORD=` avec une valeur).
  N'en invente jamais. Si `PASSWORD=unchanged`, dis-lui d'utiliser son mot de passe
  d'accès sans surveillance habituel.
- Si `UNATTENDED=unknown` et qu'aucun mot de passe n'a été défini, préviens-le en une ligne :
  sans accès sans surveillance, la connexion attendra qu'on clique sur « Accepter » sur
  le PC. Il doit l'activer une fois, devant le PC (voir README.md).

## 3. En cas de problème

- `ERROR=not_found` : AnyDesk n'est pas trouvé. Demande où il se trouve, ou propose
  de définir la variable `ANYDESK_PATH`. Ne télécharge et n'installe rien sans son accord.
- `ERROR=not_admin` pour `new-password` : le mot de passe n'a pas été changé. Donne quand même
  l'ID et rappelle-lui son mot de passe habituel.
- `STATUS=offline` : AnyDesk n'est pas joignable (réseau, ou service arrêté). Relance une fois
  avec `on`, puis signale le problème.
- `ERROR=service_stopped` (Windows) : le service AnyDesk est arrêté et le script n'a pas pu
  le redémarrer (pas de droits admin). Ne relance pas `on` en boucle : explique-lui qu'il faut
  relancer Claude Code en administrateur, ou que quelqu'un devant le PC ouvre AnyDesk et
  accepte la demande admin. Pour l'éviter : ne jamais « Quitter » AnyDesk depuis l'icône
  près de l'horloge (fermer la fenêtre suffit).
- Ne touche à aucun autre réglage d'AnyDesk, et n'éteins ni ne redémarre le PC.
