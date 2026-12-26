#!/usr/bin/env bash
set -u

hook="$(dirname "$0")/../../plugins/coding-conventions/hooks/markdown-reminder.sh"
failures=0

expect_path() {
  local name=$1 root=$2 output
  output=$(CLAUDE_PLUGIN_ROOT="$root" bash "$hook")
  if jq -e --arg expected_path "$root/conventions/docs-conventions.md" \
    '.hookSpecificOutput | .hookEventName == "PostToolUse" and (.additionalContext | contains($expected_path))' <<<"$output" >/dev/null 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name: expected valid JSON naming '$root', got '$output'"
    failures=$((failures + 1))
  fi
}

expect_path "a Unix plugin root" "/home/me/.claude/plugins/coding-conventions"
expect_path "a Windows plugin root" 'C:\Users\me\.claude\plugins\coding-conventions'
expect_path "a plugin root with a space" "/Users/me/my plugins/coding-conventions"
expect_path "a plugin root with a double quote" '/home/me/"plugins"/coding-conventions'

exit $((failures > 0))
