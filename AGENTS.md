# AGENTS.md — Enterprise AI Governance Add-on for Splunk

Repository-specific instructions for coding agents.

## Commands

Run commands from the repository root. Prefer existing `make` targets and use `make help` to see the current supported workflows.

- Build the add-on into `output/`: `make build`.
- Perform setup, build, and package: `make package`.
- Start the Docker development environment after building: `make run`
- After changing `docs/`, run `make docs-build` to generate the static documentation site and review the output for errors.

## Testing

- Run the default unit suite: `make test`.
- Run UCC modular-input functional tests: `make modinput-test`.
- If a target prints a skip message, report that no tests ran.

## Documentation

- Document user-facing additions, changes, and removals in `docs/`, including modular inputs and configuration options:
    - Update the existing section in `docs/readme.md` or the relevant page under `docs/`.
    - Add a dedicated section when none covers the topic.
- If `docs/readme.md` exists:
    - Preserve its "Getting Started", "Usage", and "Versions Supported" sections.
    - Follow its guidance on filling each section and subsection.
- Keep shared account setup and prerequisites in one place as done in section "Provider permissions and scopes" and link to them from the input instructions.
- Map each input to its required vendor roles, API permissions, or scopes where applicable.
- Keep the shared sourcetype reference current in the "Sourcetype" section:
    - Identify the exact sourcetypes each input emits and the data they contain.
    - Include a Splunk search in the input instructions to verify collection.
- For a new or changed input:
    - Explain what it collects and which API or data source it uses,
    - Update affected guides and links.
    - Document how to configure it in Splunk Web and `inputs.conf` where supported.
    - Match the input name, field labels, stanza keys, required fields, defaults, and allowed values to the implementation.
    - Use the upgrade guidance to explain what happens to configured inputs and what users need to do, including any changes to settings, sourcetypes, or checkpoints.
- For a removed input or an updated or removed dependency:
    - Update affected guides and links.
    - Update the "Upgrade" section in `docs/readme.md`. Create it if it is missing.
    - Explain what happens to configured inputs and what users need to do to upgrade, including any changes to settings, sourcetypes, or checkpoints.
- Document how to diagnose input-specific collection failures, retry collection, and backfill data where supported in a "Troubleshooting" section of `docs/readme.md`.


## Git Workflow

- Commit messages: follow [Conventional Commits](https://www.conventionalcommits.org/) (feat:, fix:, chore:, docs:, etc.).
- Pre-commit hooks must pass before committing. Run `pre-commit run --all-files` to check.


## Code Style

- Use the hooks configured in `.pre-commit-config.yaml`; do not copy tool versions or hook inventories into this file.
- Do not modify `.pre-commit-config.yaml` or files it explicitly references as hook configuration.
- Files selected by a hook for validation, linting, formatting, or scanning may be edited as part of the task. Run the configured hooks and address any failures.
- New and updated unit tests must use pytest. Do not introduce new `unittest.TestCase`-based tests.


## Boundaries

- Do not edit the shared, template-enforced `Makefile`.
- `globalConfig.json` drives UCC-generated UI and input configuration; rebuild after changing it.
- Do not edit or commit files under `output/`.
- Do not commit, print, or expose values from `.env`, keys, OAuth credentials or credential-bearing environment variables.
- Update `docs/` when changing user-facing behavior.
- Do not edit `README.md`, `.github/`.
- Never skip pre-commit hooks, or route around by adding `# noqa`, or equivalent suppressions to silence a rule you would otherwise want to disable in config.
