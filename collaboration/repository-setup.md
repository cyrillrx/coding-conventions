# Repository Setup

What a repository needs once, when it is created, for the other conventions to hold: apply the merge settings to every new repository, and check them on an existing one. The Claude Code plugins are optional: commit them once the team trusts their source.

## Merge settings

Pull requests are merged by squash, and the squash commit takes its title and body from the PR ([Git & Collaboration](git-and-collaboration.md#7-pull-request-etiquette)). The settings that enforce it live on the forge, outside the history, so a clone or a fork does not carry them. Apply them with the [GitHub CLI](https://cli.github.com/):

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

## Claude Code plugins

The conventions are published as a Claude Code plugin marketplace ([Claude Code plugins](../README.md#claude-code-plugins)). Commit it to the project's `.claude/settings.json`, so that every contributor who trusts the folder gets the same plugins without installing them by hand:

```json
{
  "extraKnownMarketplaces": {
    "cyrillrx-conventions": {
      "source": { "source": "github", "repo": "cyrillrx/coding-conventions" }
    }
  },
  "enabledPlugins": {
    "git-workflow@cyrillrx-conventions": true,
    "kotlin-conventions@cyrillrx-conventions": true,
    "compose-conventions@cyrillrx-conventions": true,
    "coding-conventions@cyrillrx-conventions": true,
    "project-health@cyrillrx-conventions": true
  },
  "permissions": {
    "allow": ["Read(~/.claude/plugins/cache/cyrillrx-conventions/**)"]
  }
}
```

- **`enabledPlugins`**: `git-workflow`, `coding-conventions` and `project-health` go in every project: the workflow, the general rules, the audit and the backlog ranking do not depend on the stack. Keep the others to match it: `kotlin-conventions` goes with Kotlin code, and `compose-conventions` only with a project that has screens: a server or a library leaves it out.
- **`permissions`**: lets the agent read, without a prompt, the convention files the plugins' hooks point to, in the plugin cache, outside the project folder. Without it, every session asks for that read, and a non-interactive `claude -p` run is refused it and works without the conventions.

> **Heads up:** `enabledPlugins` installs and enables these plugins for anyone who trusts the project folder, without an explicit `/plugin install` prompt. Only commit this once your team is comfortable trusting `cyrillrx/coding-conventions` as a code source: the skills can run git and `gh` commands on contributors' machines.
