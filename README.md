# claude-skill-anydesk

A Claude Code skill: `/anydesk` starts AnyDesk on your computer and gives you its ID,
so you can connect to it from your phone while you drive Claude Code through Remote Control.
Works on Windows, macOS and Linux.

Full guide (in French): [`anydesk/README.md`](anydesk/README.md).

## Install

**Windows (PowerShell)**
```powershell
git clone https://github.com/Gustor1/claude-skill-anydesk.git $env:TEMP\claude-skill-anydesk
New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null
Copy-Item -Recurse -Force "$env:TEMP\claude-skill-anydesk\anydesk" "$HOME\.claude\skills\"
```

**macOS / Linux**
```bash
git clone https://github.com/Gustor1/claude-skill-anydesk.git /tmp/claude-skill-anydesk
mkdir -p ~/.claude/skills && cp -r /tmp/claude-skill-anydesk/anydesk ~/.claude/skills/
```

Then restart Claude Code, and turn on **unattended access** in AnyDesk
(Settings > Security) once, while you are at the computer.

## Use

| Command | What it does |
|---|---|
| `/anydesk` | starts AnyDesk and shows its ID |
| `/anydesk new-password` | same, and sets a fresh random password (needs admin) |
| `/anydesk status` | shows the ID and online state, changes nothing |
| `/anydesk off` | changes the password if it can, then closes AnyDesk |
