#!/usr/bin/env bash

# Escaped with sed rather than jq, which a Windows machine often lacks.
root=$(printf '%s' "$CLAUDE_PLUGIN_ROOT" | sed 's/[\\"]/\\&/g')

printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"This project follows the documentation conventions in %s/conventions/docs-conventions.md. Read that file in full before writing more Markdown."}}\n' "$root"
