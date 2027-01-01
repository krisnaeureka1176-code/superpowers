# Gitleaks security checks
GitHub Actions scans the committed source and fetched Git history on pushes/pull requests and can be run manually. Release workflows call the same scanner as a required dependency. The scanner is pinned to official Gitleaks v8.30.1 with verified Linux x64 SHA-256. Only counts and result codes are logged; no finding reports are uploaded. This does not prove that all credentials or vulnerabilities are absent.
## Local pre-commit gate
In each local clone, install the official Gitleaks CLI version from https://github.com/gitleaks/gitleaks/releases. Install the pre-commit framework and preserve its existing configuration. Then run:
```sh
pre-commit install
```
The included hook scans the staged tree and blocks the commit if a potential secret is found or the scanner is unavailable. GitHub Actions cannot enforce a hook on other developers' computers or prevent a commit made directly through GitHub's API; server-side CI runs after the commit. Do not bypass a failed check. Release gating applies to the automated workflows in this repository, not manual release creation or external hosting deployment.
## Findings
Do not paste credential values or raw scanner reports into chat or tickets. Investigate securely, rotate actual compromised credentials, remove them from tracked source and coordinate any necessary history remediation with the owner. Never force-push or rewrite history automatically.
