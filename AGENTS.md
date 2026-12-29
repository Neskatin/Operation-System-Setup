# Repository Guidelines

## Scope

This repository contains idempotent workstation setup scripts for macOS, Windows, and Fedora:

- `src/mac/mac.install.zsh`: Zsh and Homebrew
- `src/windows/windows.install.ps1`: PowerShell and winget
- `src/linux/fedora.install.bash`: Bash, DNF, and Flatpak

Keep behavior aligned across platforms where the same tool or configuration is supported. Do not add generated files, downloaded installers, credentials, tokens, certificates, or machine-specific state to the repository.

## Script Structure

Organize each script in execution order:

1. Interpreter directive and strict mode
2. User-overridable configuration
3. Reused helper functions
4. Platform and privilege prerequisites
5. Repository and package-manager setup
6. OS updates
7. Software grouped by purpose
8. Runtime configuration
9. Filesystem setup
10. Manual follow-up notes

Use section comments for major phases and short comments only where the reason for a command is not obvious. Keep the main execution flow readable from top to bottom.

## Helper Functions

- Create a helper only when it has at least two call sites and removes meaningful duplication.
- Inline one-off setup steps in the relevant section. Do not create functions merely to label or group a single block.
- A single-use function is acceptable only when required by a callback, trap, recursion, or language/runtime constraint; explain the reason in a comment.
- Keep helpers focused on one operation, give them verb-based names, and pass inputs explicitly.
- Prefer existing helpers and native package-manager features over adding overlapping abstractions.
- In Bash and Zsh, declare function-local variables with `local`. In PowerShell, use approved verb-noun names and typed mandatory parameters where useful.

## Reliability And Safety

- Enable strict error handling: `set -Eeuo pipefail` in Bash, `set -e`, `set -u`, and `set -o pipefail` in Zsh, and `Set-StrictMode -Version Latest` with `$ErrorActionPreference = "Stop"` in PowerShell.
- Make every operation idempotent. Check the authoritative package manager or target state before installing, appending, enabling, moving, or linking.
- Quote every shell expansion unless intentional word splitting is required and documented. Use arrays for command arguments and package lists.
- Use `[[ ... ]]` or `[ ... ]` for tests, `command -v` for executable discovery, and structured parsers such as `jq` for JSON.
- Do not parse human-oriented package-manager output when a stable query or exit status exists.
- Fail early with an actionable message when the OS, required privilege, download, or expected artifact is unavailable.
- Request elevation only for commands that need it. Never run the entire Unix script as root.
- Create temporary directories with `mktemp -d` and register cleanup immediately with a trap.
- Do not delete or overwrite user data. Restrict `rm -rf` to paths created and owned by the script, and validate those paths first.

## Downloads And External Installers

- Prefer the platform package manager over direct downloads.
- Use HTTPS and fail on HTTP errors (`curl -fsSL` or equivalent).
- Pin versions through configuration variables when practical. Verify checksums or signatures when the publisher provides them.
- Never execute a downloaded script without strict pipeline failure handling and a trusted, explicit source.
- Resolve downloaded metadata with a structured parser and validate that required fields are non-empty before use.

## User Experience

- Prefer unattended package-manager flags while preserving clear failure output.
- Print concise status messages for installs, already-satisfied state, and manual follow-up work.
- Keep configurable versions at the top of the script and allow environment-variable overrides on Unix.
- Preserve existing user configuration. Append a clearly marked block only when it is absent; do not replace an entire shell profile or config file.
- Keep platform-specific paths based on `$HOME`, environment variables, or documented configuration rather than a username.

## Formatting

- Follow `.editorconfig` and `.gitattributes`; Unix scripts use LF and PowerShell uses CRLF.
- Use two-space indentation in Bash and Zsh and four-space indentation in PowerShell.
- Keep lines at or below 120 characters when practical. Split long commands with arrays or readable continuations.
- Use `snake_case` for Bash/Zsh functions and variables, `UPPER_SNAKE_CASE` for exported configuration, and `PascalCase`/approved verb-noun naming for PowerShell.

## Validation

Run the relevant static checks after every change:

```bash
bash -n src/linux/fedora.install.bash
zsh -n src/mac/mac.install.zsh
shellcheck src/linux/fedora.install.bash
pwsh -NoProfile -Command '$errors = $null; [System.Management.Automation.Language.Parser]::ParseFile("src/windows/windows.install.ps1", [ref]$null, [ref]$errors) > $null; if ($errors) { $errors; exit 1 }'
```

If a tool is unavailable, report that explicitly. Do not run an installer against the host merely to validate syntax. For behavior changes, test with command mocks or in a disposable VM/container and verify both a clean install and a second idempotent run.

Update `README.md` whenever supported software, configuration variables, prerequisites, paths, or manual steps change.
