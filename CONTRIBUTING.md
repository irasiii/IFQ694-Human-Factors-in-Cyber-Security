# Working in this repo

Every branch, commit and pull request carries a Jira issue key (`IHFICS-<number>`). Once the GitHub for Jira app is connected, that key makes the work appear on the Jira issue automatically.

## Branches

```
<type>/IHFICS-<number>-short-description
```

Types: `feature`, `docs`, `evidence`, `fix`.

Examples:

- `docs/IHFICS-16-network-diagram`
- `evidence/IHFICS-23-campaign1-screenshots`

Create the branch from the Jira issue ("Create branch" in the development panel) and the name is filled in for you.

## Commits

```
IHFICS-<number> <what changed>
```

Example: `IHFICS-13 Add MailHog configuration notes`

### Smart commits

Add commands after the key to update Jira from the commit message:

| Command | Example | Effect |
|---|---|---|
| `#comment` | `IHFICS-21 #comment Nmap scan output added` | Adds a comment to the issue |
| `#time` | `IHFICS-21 #time 1h 30m Network recon` | Logs work time |
| `#in-progress`, `#done` | `IHFICS-21 #done Scan results committed` | Moves the issue (transition name must match the board) |

Smart commits only work when the commit author's email matches a Jira user's email.

## Pull requests

- Title: `IHFICS-<number> <summary>`
- One Jira issue per pull request where possible
- At least one teammate reviews before merging into `main`

## What never goes in the repo

- Real email addresses, real organisations or real people
- Real credentials of any kind (lab test credentials in evidence must be clearly fictional)
- VM images or other large binaries
