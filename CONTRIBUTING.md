# Contributing to ChainDeploy

## Development Principles

- Keep changes scoped and reviewable.
- Preserve type safety and test coverage when introducing new behavior.
- Prefer explicit interfaces over implicit coupling between services.
- Document operational or architectural impact in the same change set.

## Workflow

1. Create a feature branch from `main`.
2. Install backend, frontend, and contract dependencies.
3. Run `make lint` and `make test` before opening a pull request.
4. Describe user-visible behavior, operational impact, and rollback notes in the PR.

## Pull Requests

- Include tests for functional changes.
- Update `README.md` or `docs/architecture.md` when interfaces or operations change.
- Call out required environment changes explicitly.
- Keep commit messages aligned with the logical history of the change.
