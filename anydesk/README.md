# Skill /anydesk : installation

Ce skill démarre AnyDesk sur ton PC et te donne l'ID pour t'y connecter depuis ton
téléphone. Tu tapes `/anydesk` dans la session Remote Control, Claude fait le reste.
Il marche sur Windows, macOS et Linux.

## 1. Copier le dossier

Copie le dossier `anydesk/` entier (avec `SKILL.md` et `scripts/`) ici :

- **Windows** : `C:\Users\<toi>\.claude\skills\anydesk\`
- **macOS / Linux** : `~/.claude/skills/anydesk/`

Redémarre Claude Code. `/anydesk` apparaît dans la liste des commandes.

## 2. Activer l'accès sans surveillance (une seule fois, devant le PC)

Sans ce réglage, quand tu te connectes depuis le tel, AnyDesk attend que quelqu'un
clique sur « Accepter » sur le PC, et ça ne marche pas si tu n'es pas là.

1. Ouvre AnyDesk, puis **Paramètres** (☰) > **Sécurité** (déverrouille si besoin).
2. Coche **Activer l'accès sans surveillance** et choisis un mot de passe solide.
3. De préférence, **installe** AnyDesk (pas la version portable). Le service tourne alors
   même après un redémarrage.

Teste une fois depuis ton tel pendant que tu es à côté du PC.

## 3. Utilisation (depuis le tel, via Remote Control)

| Commande | Effet |
|---|---|
| `/anydesk` | démarre AnyDesk et te donne l'ID |
| `/anydesk new-password` | idem, avec un mot de passe aléatoire neuf (admin requis) |
| `/anydesk status` | ID et état en ligne, sans rien changer |
| `/anydesk off` | change le mot de passe si possible et ferme AnyDesk (sous Windows, version installée : ferme la fenêtre mais laisse le service tourner, pour que `/anydesk` marche ensuite sans demande admin) |

### Mot de passe neuf à chaque fois (optionnel)

Changer le mot de passe à distance demande les droits admin :
- **Windows** : lance Claude Code depuis un terminal ouvert « en tant qu'administrateur ».
- **Linux / macOS** : il faut que `sudo anydesk` marche sans demander de mot de passe
  (règle sudoers limitée à anydesk), ou lancer Claude Code en root (à éviter).

Sans ces droits, le skill donne l'ID et tu utilises ton mot de passe habituel.
Le mot de passe neuf passe par le chat Claude : utilise `/anydesk off` à la fin
pour qu'il ne serve plus.

## Si AnyDesk n'est pas trouvé

Indique son chemin avec la variable d'environnement `ANYDESK_PATH`, par exemple
`C:\Tools\AnyDesk.exe`, ou dis simplement à Claude où il se trouve.

## Limites

- Le PC doit être allumé et ne pas être en veille. Désactive la mise en veille
  automatique si tu comptes l'utiliser souvent.
- Sous Linux avec Wayland, AnyDesk ne peut pas toujours afficher l'écran à distance.
  Une session Xorg est plus fiable.
