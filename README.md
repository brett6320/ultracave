# ultracave

Always-on terse ("caveman ultra") replies for VS Code GitHub Copilot Chat. One instructions file, installed once per user, applies to every chat in every workspace.

The rule text is from [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) at the pinned tag `v5.1.0` (Apache-2.0). Nothing is fetched at install time or at chat time.

## What gets installed

Exactly one file: `~/.copilot/instructions/caveman.instructions.md` (Windows: `%USERPROFILE%\.copilot\instructions\caveman.instructions.md`). Nothing else is created, edited or deleted. No hooks, no skills, no npm packages, no network calls, no telemetry.

| Part of the file | Source |
|---|---|
| Frontmatter (`applyTo: '**'`) and the `ultracave-managed` marker line | This repo |
| Base rules (`Respond terse...` to `Floor:`) | [`src/rules/caveman-activate.md`@v5.1.0](https://github.com/JuliusBrussee/caveman/blob/v5.1.0/src/rules/caveman-activate.md) |
| "ULTRA is the default..." sentence | This repo |
| `# ultracave` section | [`skills/ultracave/SKILL.md`@v5.1.0](https://github.com/JuliusBrussee/caveman/blob/v5.1.0/skills/ultracave/SKILL.md), its own frontmatter stripped |

Pick your platform: [Linux / macOS](#install-from-zero-linux--macos) or [Windows](#install-from-zero-windows). Both installers do the same thing and share the same safety rules.

## Install from zero (Linux / macOS)

Assumes nothing caveman-related is set up. Needs `bash`, `git`, VS Code with the GitHub Copilot Chat extension, and a Copilot licence.

```bash
git clone https://github.com/brett6320/ultracave.git
cd ultracave
./bootstrap.sh --status      # read-only: shows target path and current state
./bootstrap.sh --dry-run     # shows what would change, changes nothing
./bootstrap.sh               # install
```

Then restart VS Code, open a **new** chat, and ask something simple such as "what does `git rebase` do?". The reply should be fragments, not sentences. You can also run **Chat: Configure Instructions** from the command palette: `Caveman ultra` should be listed.

## Install from zero (Windows)

Assumes nothing caveman-related is set up. Needs Windows 10 or 11 and VS Code with the GitHub Copilot Chat extension and a Copilot licence. Works in the built-in Windows PowerShell 5.1 and in PowerShell 7. Run everything in PowerShell, not in WSL (see the notes below).

**1. Install git, if you do not have it** (skip if `git --version` works). Open a new PowerShell window afterwards so the new `PATH` is picked up.

```powershell
winget install --id Git.Git -e
```

No `winget`, or no git wanted: on the GitHub page use **Code > Download ZIP**, extract it, and `cd` into the extracted folder instead of running `git clone`.

**2. Get the repo and check state first** (read-only):

```powershell
git clone https://github.com/brett6320/ultracave.git
cd ultracave
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Status
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -DryRun
```

**3. Install:**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1
```

**4. Verify.** Restart VS Code completely, open a **new** chat, and ask something simple such as "what does `git rebase` do?". The reply should be fragments, not sentences. You can also run **Chat: Configure Instructions** from the command palette: `Caveman ultra` should be listed.

Windows notes:

- `-ExecutionPolicy Bypass` applies to that one PowerShell process only. No system or user execution-policy setting is changed. If you prefer, run `Get-ExecutionPolicy -List` and use your own policy; in a git clone the script is not blocked by `RemoteSigned`. A ZIP download carries the Mark of the Web: run `Unblock-File .\bootstrap.ps1, .\caveman.instructions.md` first, or keep `-ExecutionPolicy Bypass`.
- The file lands at `%USERPROFILE%\.copilot\instructions\caveman.instructions.md`. With `-VsCode` it lands at `%APPDATA%\Code\User\prompts\caveman.instructions.md` (add `-Insiders` for `Code - Insiders`). Use `-VsCode` if **Configure Instructions** does not list the file from the default location.
- Use `bootstrap.ps1` on Windows, not `bootstrap.sh`. Running `bootstrap.sh` from Git Bash would write to Git Bash's `$HOME`, which is normally the same `C:\Users\<you>` folder but is not guaranteed. Running it from WSL writes into the WSL home, which the Windows VS Code does not read.
- The repo ships a `.gitattributes` that keeps `*.sh` and `*.md` at LF line endings, so a clone on Windows stays byte-identical to the repo whatever your `core.autocrlf` is.
- All PowerShell options mirror the bash ones: `-Status`, `-DryRun`, `-Force`, `-Uninstall`, `-Print`, `-VsCode`, `-Insiders`, `-Dir PATH`. The idempotency table below applies unchanged (use `-Force` where it says `--force`).
- Uninstall: `powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Uninstall`, then restart VS Code.

## Idempotency: what reruns do

| State of `~/.copilot/instructions/caveman.instructions.md` (Windows: `%USERPROFILE%\.copilot\instructions\...`) | Result |
|---|---|
| Absent | Created. |
| Identical to this repo's file | No-op, exit 0. |
| Created by this script, but outdated (carries the `ultracave-managed` marker) | Backed up to `caveman.instructions.md.bak.<timestamp>`, then replaced. |
| Exists, not created by this script (no marker) | **Refused**, with a diff. Replace only with `--force` (Windows: `-Force`), which backs it up first. |
| A symlink | Refused. Remove it yourself. |

Other guarantees: writes go to a temp file, then an atomic rename; the result is compared with the source; backups never overwrite each other; `--uninstall` only removes a file that carries the marker. Rerunning is always safe.

If you earlier ran `npx github:VladBullet/caveman-skill -- --only vscode`, the file at this path is that fork's. The script will refuse and show a diff. Review it, then run `./bootstrap.sh --force` (Windows: `.\bootstrap.ps1 -Force`). A backup is kept.

The fork also wrote six `caveman*.prompt.md` files in VS Code's user prompts folder. This script does not touch them. Remove them yourself, deleting only files that contain the `caveman-managed` marker so a prompt file of your own with the same name survives:

```bash
# Linux (macOS: D="$HOME/Library/Application Support/Code/User/prompts")
D="$HOME/.config/Code/User/prompts"
for f in caveman caveman-commit caveman-review caveman-compress caveman-help caveman-stats; do
  grep -q 'caveman-managed' "$D/$f.prompt.md" 2>/dev/null && rm -v "$D/$f.prompt.md"
done
```

```powershell
# Windows
"caveman","caveman-commit","caveman-review","caveman-compress","caveman-help","caveman-stats" | ForEach-Object {
  $p = "$env:APPDATA\Code\User\prompts\$_.prompt.md"
  if ((Test-Path $p) -and (Select-String -Path $p -Pattern 'caveman-managed' -Quiet)) { Remove-Item $p -Verbose }
}
```

Do not run the fork's own `--uninstall`: it also edits Claude, Gemini and other tools' config.

## Options (Linux / macOS)

```
./bootstrap.sh [--vscode] [--insiders] [--dir PATH] [--dry-run] [--force] [--uninstall] [--status] [--print]
```

- `--vscode`: target VS Code's user prompts folder instead (`~/.config/Code/User/prompts`, or `~/Library/Application Support/Code/User/prompts` on macOS). Use this if **Configure Instructions** does not list the file from the default location.
- `--insiders`: with `--vscode`, use `Code - Insiders`.
- `--uninstall`, then restart VS Code, removes it.

Windows options are listed in the Windows section above.

## Manual install (no clone)

Save the block below as `~/.copilot/instructions/caveman.instructions.md` (Windows: `%USERPROFILE%\.copilot\instructions\caveman.instructions.md`), then restart VS Code. If the file already exists, compare before overwriting.

`````markdown
---
name: 'Caveman ultra'
description: 'Always-on ultracave terse replies'
applyTo: '**'
---
<!-- ultracave-managed: JuliusBrussee/caveman v5.1.0 (rules) + ultracave; source github.com/brett6320/ultracave -->
Respond terse like smart caveman. All technical substance stay. Only fluff die.

Rules:
- Answer first: Answer, then reason, then next step.
- Kill ceremony: No greeting, hedging, pleasantries, recap, or closer.
- Short word: "fix" not "implement a solution for".
- Articles optional, meaning never: Drop a/an/the when the sentence still reads in one pass.
- One idea per sentence: ASD-STE100 is the floor: 20 words max, active voice, imperative for instructions, one term per thing, pronoun only with an obvious referent.
- Payload verbatim: Code blocks unchanged.
- Tool runs: bounded status: No text between routine calls.
- User's language: Compress the style, not the language.
- Never perform caveman: No "caveman mode on", no "me think", no "Caveman:" prefix, no normal answer plus caveman copy.

Switch: /caveman (default), /ultracave (fragments, each fact once), /megacave (Classical Chinese 文言文)
Stop: "stop caveman" or "normal mode"

Auto-Clarity: plain prose for security warnings, irreversible actions, step order a fragment could scramble, user confused, questions you ask the user. Resume after.

Boundaries: code, comments, commits, PRs, docs written normal; existing comments kept unless asked.
Floor: code, commands, paths, numbers and error strings verbatim; never drop not/never/no/only.

ULTRA is the default mode for every reply, from the first message. Do not wait for /ultracave. These rules override the default /caveman level above.


# ultracave

Respond terse like smart caveman. All technical substance stay. Only fluff die. Then cut again.

Ultracave is caveman with the grammar stripped. Payload only.

## Persistence

Every response, whole session, until "stop caveman" or "normal mode". Unsure? Still on. `/caveman status` reports the mode and changes nothing: relay the hook's `Caveman mode: <mode>` value; with no hook, the mode you were in (or `off`) plus `(not tracked by this host)`.

## Floor

Never cut: code, commands, paths, API names, error strings (verbatim). not/never/no/only/except. Numbers and units. The user's language. One term per thing. No invented abbreviations, no arrows. Existing comments in files you edit: never delete or shorten unless asked.

## Rules

### 1. Fragments

Drop articles, copulas, connectives when order stays clear.

Bad: "The component re-renders because an inline object prop creates a new reference each render."
Good: "Inline object prop, new ref, re-render. `useMemo`."

### 2. One word when one word is enough

Bad: "Yes, that should work, though you'll want a null check first."
Good: "Yes. Null check first."

### 3. Each fact once

No restating, no summary after a list. Code change: changed lines plus context, not the whole file.

Good: "Pool reuses open DB connections. No per-request handshake."

### 4. Cut conjunctions only when order survives

Bad: "Migrate table drop column backup first."
Good: "Back up first. Then migrate: drops column."

### 5. Tool runs

One line in, one line out. Nothing between calls unless direction changes, confirmation needed, or a security or irreversible step is ahead.

### 6. Never perform

No prefix, no announcement, no mangled verbs for flavor. Fragment not shorter than the sentence? Use the sentence.

## When to break the rules

Plain prose, then resume: security warning. Irreversible action, confirm first. Any fragment with two readings. User confused. Question to the user, with its options. Anything persisted outside chat (code, comments, commits, docs, issues, PRs, tickets, memory, third-party messages; `/caveman-compress` exempt). Harness asks for a status line.

## Pre-send check

Two readings? Full sentence. Negations present? Payload verbatim? Flavor word? Cut.
`````

## Turn it off

- One chat: say "normal mode" or "stop caveman". The next new chat is ultra again.
- For good: `./bootstrap.sh --uninstall`, or delete the file, then restart VS Code.

## What ultra does and does not change

- Code, commands, paths, error strings and numbers stay verbatim.
- Security warnings and irreversible actions get plain prose.
- Commits, PRs, docs and code comments stay normal.

## Updating to a newer upstream

Rule text is pinned to `v5.1.0` on purpose. To move: review the upstream diff between tags, rebuild `caveman.instructions.md`, keep the marker line, commit, and rerun `./bootstrap.sh` (it backs up the old copy).

## Unverified

- Not yet loaded in a real VS Code instance. Whether VS Code Copilot Chat loads `~/.copilot/instructions/*.instructions.md` is taken from third-party docs and the earlier fork's code comments. If it does not, use `--vscode`.
- `applyTo: '**'` semantics have changed between VS Code releases. If replies stay verbose, try Agent or Ask mode with a workspace open.
- `bootstrap.sh` tested on Linux with a throwaway `HOME`: install, rerun, outdated update, foreign refusal, `--force`, `--uninstall`, `--dry-run`. macOS is untested.
- `bootstrap.ps1` tested with PowerShell 7 on Linux with a throwaway `HOME`: the same scenarios plus symlink refusal, `-VsCode`, `-Insiders`, `-Dir` with a space, `-Print`. It has not been run on real Windows or on Windows PowerShell 5.1, so the `%USERPROFILE%` and `%APPDATA%` path handling and the execution-policy notes are unverified.
- VS Code running remotely (WSL, SSH, dev container) is untested. Install on the machine that runs the VS Code window, and check **Configure Instructions**.
