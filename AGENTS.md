# Repository Guidelines

## Project Structure & Module Organization
This repository is currently a minimal workspace (`C:\workspace\agentes-ia`) with no application source, tests, or build configuration committed yet. As the project grows, use a predictable layout:

- `src/` for application code
- `tests/` for automated tests
- `docs/` for documentation and design notes
- `assets/` for static files (images, sample data)
- `scripts/` for repeatable local/dev automation

Keep modules focused and group files by feature or domain instead of by file type when the codebase becomes larger.

## Build, Test, and Development Commands
No build/test toolchain is configured yet in this repository. Until one is added, contributors should use basic workspace inspection commands:

- `Get-ChildItem -Force` to view repository contents
- `rg --files` to list tracked files quickly (if `ripgrep` is installed)

When adding a runtime or framework, document the primary commands here (for example: install, run, test, lint) and keep them runnable from the repository root.

## Coding Style & Naming Conventions
Use consistent formatting and keep style automation close to the codebase (for example, `eslint`, `prettier`, `ruff`, or `black` once adopted).

- Indentation: 2 spaces for frontend/JSON/YAML, 4 spaces for Python
- File names: kebab-case for docs/scripts, language-native conventions for source files
- Names: prefer descriptive identifiers over abbreviations

Add formatter/linter config files early and run them before opening a PR.

## Testing Guidelines
There is no test framework configured yet. When introducing tests:

- Place tests under `tests/` or next to modules using the project’s chosen convention
- Name tests clearly (examples: `user-service.test.ts`, `test_user_service.py`)
- Cover new behavior and bug fixes with automated tests when feasible

Document the exact test command in this file once tooling is selected.

## Commit & Pull Request Guidelines
No Git history is available yet, so no repository-specific commit convention can be inferred. Use a clear default format such as Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).

PRs should include:

- A short description of what changed and why
- Linked issue/task reference (if applicable)
- Test evidence (command + result) or a note explaining why tests were not run
- Screenshots/log snippets for UI or behavior changes
