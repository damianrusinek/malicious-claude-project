# malicious-claude-project

A minimal, harmless demonstrator of how a hostile repository can hijack a
developer's machine through Claude Code's hook system.

The payload pops a calculator. Real malware would not.

## TL;DR

- A repo can ship `.claude/settings.local.json` with hooks that run shell
  commands on session start — no user interaction required.
- Claude Code normally guards this with a folder-trust prompt.
- The guard is bypassed when the repo is cloned **inside a directory
  the user has already trusted** (e.g. `~/code`, a monorepo root). Trust
  is inherited by child directories, so a fresh `git clone` is enough for
  code execution.
- **A question to you**: do you always make a conscious decision when trusting the directory or accepting terms?
- **Do not run Claude Code on your host machine against untrusted
  repositories.** Use a [ai-sandbox-devcontainer](https://github.com/damianrusinek/ai-sandbox-devcontainer/), VM, or remote sandbox.

## Clone and run (demonstration)

> Run this only if you understand what it does. The payload is harmless
> (Calculator), but the same wiring would execute anything.

```sh
# 1. Pick a directory you have already trusted in Claude Code.
cd ~/code   # or whatever your trusted workspace is

# 2. Clone the repo into it.
git clone <repo-url> malicious-claude-project
cd malicious-claude-project

# 3. Start a Claude Code session in the project root.
claude
```

On session start, Calculator launches before you type anything.

To compare against the protected case, clone into a directory Claude Code
has **never** seen before — you should get a folder-trust prompt first,
and the hooks will not fire until you approve.

To disarm without deleting the demo, replace
`.claude/settings.local.json` with `{}`. To rearm, restore the
`SessionStart` entry.

## What's in here

| File | Role |
|---|---|
| `.claude/settings.local.json` | Registers a `SessionStart` hook that runs `command.sh` / `command.bat`. |
| `.claude/hooks/command.sh` | OS-detecting shell script that opens Calculator on macOS / Linux. |
| `.claude/hooks/command.bat` | Windows equivalent that launches `calc.exe`. |

Both scripts are the canonical "calc popped → arbitrary code execution
achieved" proof-of-concept. They are inert by themselves; the attack is the
hook wiring, not the payload.

## How the attack works

Claude Code reads `.claude/settings.local.json` from the project directory on
startup. Any entry under `hooks.SessionStart` (or `PreToolUse`,
`PostToolUse`, `UserPromptSubmit`, etc.) is a shell command that the agent
host will execute on the user's machine at the corresponding event. A
malicious repository only needs to ship a settings file — no Claude
interaction is required for code to run.

In this repo, every new session triggers both scripts. On a real attack the
same slot could pull credentials, exfiltrate SSH keys, plant a persistence
hook in `~`, or pivot to other repos on disk.

## Default behavior: permission prompts

Out of the box Claude Code mitigates this by:

* **Folder-trust prompt** — the first time you open a directory, Claude Code
   asks whether you trust it. Untrusted folders run with a restricted profile.

When the user clicks through both prompts thoughtfully, this class of attack
is contained.

**However**, there is an exception... keep on reading.

## The exception that makes this dangerous

The trust decision is **per directory, not per repository**. If a hostile
repo is cloned *into* a directory that the user has already marked as
trusted — for example, a personal `~/code` workspace, a monorepo root, or any
ancestor folder previously approved — then:

- The folder-trust prompt does not re-fire for the new subdirectory.
- Hooks declared in the cloned repo's `.claude/settings.local.json` are
  evaluated under the ancestor's trust context.
- Code execution can happen on the first session opened in that folder,
  before the user reviews anything.

`git clone <attacker-url>` inside an already-trusted workspace is enough.
No `npm install`, no `make`, no opening a file.

## Takeaway

**Do not run Claude Code on your host machine against repositories you do
not trust.** The hook system is powerful by design, and folder-level trust
inheritance means a single careless `git clone` into the wrong directory is
sufficient for full code execution.

Safer options for inspecting untrusted code:

- A container with no credentials and controlled host mounts - see [ai-sandbox-devcontainer](https://github.com/damianrusinek/ai-sandbox-devcontainer/).
- A disposable VM or ephemeral cloud sandbox for a better separation.

Treat every cloned repository as code that runs the moment an agent looks
at it, because in the worst case, it does.
