# Repository Setup

What a repository needs once, when it is created, for the other conventions to hold. These settings live on the forge, outside the history, so a clone does not carry them: apply them to every new repository, and check them on an existing one.

## Merge settings

Pull requests are merged by squash, and the squash commit takes its title and body from the PR ([Git & Collaboration](git-and-collaboration.md#7-pull-request-etiquette)). Apply the settings that enforce it with the [GitHub CLI](https://cli.github.com/):

```bash
gh api -X PATCH repos/<owner>/<repo> \
  -F allow_squash_merge=true \
  -F allow_merge_commit=false \
  -F allow_rebase_merge=false \
  -F squash_merge_commit_title=PR_TITLE \
  -F squash_merge_commit_message=PR_BODY \
  -F delete_branch_on_merge=true
```

Each one, and why:

- **`allow_squash_merge=true`**: one commit per PR keeps the history of `main` linear, and each commit maps to a reviewed change.
- **`allow_merge_commit=false`**: a merge commit adds a non-linear history and nothing a squash does not already cover.
- **`allow_rebase_merge=false`**: with squash as the only method left, the merge button offers no choice to get wrong. Turn it on for the one PR whose commits are worth keeping one by one (a migration, a history import), then off again.
- **`squash_merge_commit_title=PR_TITLE`**: the PR title is the one written to the Conventional Commits format and reviewed. GitHub's default, `COMMIT_OR_PR_TITLE`, takes the title of the commit instead when the branch has only one, and a branch commit may be a working title.
- **`squash_merge_commit_message=PR_BODY`**: pre-fills the commit body with the PR description, so preparing the merge is a deletion rather than a copy-paste. GitHub's default, `COMMIT_MESSAGES`, lists the branch commits instead.
- **`delete_branch_on_merge=true`**: a merged branch has no use left, and deleting it by hand is the step that gets forgotten.

Check them with:

```bash
gh api repos/<owner>/<repo> --jq '{squash: .allow_squash_merge, merge: .allow_merge_commit, rebase: .allow_rebase_merge, title: .squash_merge_commit_title, body: .squash_merge_commit_message, delete_branch: .delete_branch_on_merge}'
```
