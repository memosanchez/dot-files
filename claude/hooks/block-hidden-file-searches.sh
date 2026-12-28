#!/usr/bin/env bash

# Stop Bash searches that read hidden files, and point Claude to plain `rg`.
#
# A recursive grep over a folder that holds a .env file prints its lines, and
# the Read deny rules in settings.json don't stop that. Plain `rg` skips
# hidden files. Claude Code runs this before every Bash call, in the main
# session and in subagents, with the call as JSON on stdin; see
# https://code.claude.com/docs/en/hooks#pretooluse.
#
# This catches the ordinary ways to write such a search, not every way to read
# a hidden file.
set -euo pipefail

input="$(cat)"

# Most commands don't search; skip the parsing for those
case "$input" in
  *grep* | *rg*) ;;
  *) exit 0 ;;
esac

jq -c '
  # Drop what the shell reads as text rather than as commands: heredoc bodies,
  # comments, and quoted strings that hold spaces or operators or start with a
  # dash. A double-quoted string stays when it runs a command, as in
  # "$(grep -r x .)".
  def without_text:
    gsub("\\\\\n"; " ")
    | gsub("<<-?\\s*(?<q>[\"\u0027]?)(?<tag>\\w+)\\k<q>(?<rest>[^\n]*)\n([^\n]*\n)*?\\s*\\k<tag>(?=[\\s)]|\\z)"; .rest)
    | gsub("(?<comment>(?<![^\\s;&|(])#[^\n]*)|\u0027(?<single>[^\u0027]*)\u0027|\"(?<double>(\\\\[\\s\\S]|[^\"\\\\])*)\"";
        if .comment then ""
        elif .double and (.double | gsub("\\\\."; "") | test("\\$\\(|`")) then .double
        else .single // .double | if test("^-|[\\s;&|()]") then "_" else . end
        end);

  # Drop the words before the command itself: keywords, assignments, and
  # wrappers such as `timeout 60` with their flags and numbers.
  def without_prefix:
    until(
      length == 0 or (.[0] | test("^(if|then|elif|else|while|until|do|!|\\{\\}?|time|command|exec|nohup|nice|env|sudo|xargs|timeout|\\w+=.*|-.*|[0-9.]+[smhd]?)$") | not);
      .[1:]);

  # The command line as a list of simple commands, each a list of words ending
  # where `--` ends its options.
  def simple_commands:
    [without_text | splits("[;&|()\n`]+") | [splits("\\s+") | select(. != "")]
      | without_prefix | .[:index("--") // length]];

  def is_recursive_grep:
    (.[0] // "" | test("^(.*/)?[ef]?grep$"))
    # Letters that take a value end the cluster: the r in -er is a pattern
    and any(.[1:][]; test("^-[^-ABCDdefm]*[rR]") or test("^--(dereference-)?recursive$"));

  # Short flags such as -nu, up to a letter that takes a value
  def rg_cluster: "-(?<flags>[^-ABCEMTdefgjmrt]*)";
  def rg_flags: [.[1:][] | capture("^" + rg_cluster).flags] | add // "";

  # Each value of an option, written -g x, -gx, --glob x or --glob=x
  def rg_values($short; $long):
    range(1; length) as $i
    | if .[$i] | test("^(\(rg_cluster)\($short)|--\($long))$") then .[$i + 1] // empty
      else .[$i] | capture("^(\(rg_cluster)\($short)|--\($long)=)(?<value>.+)").value
      end;

  # rg searches a hidden file when a glob picks it, so "*" and "apps/**" do too
  def picks_env_file:
    (startswith("!") | not) and (
      split("/") | last // ""
      | gsub("\\."; "\\.") | gsub("\\*+"; ".*") | gsub("\\?"; ".")
      | gsub("\\{"; "(") | gsub("\\}"; ")") | gsub(","; "|")
      | . as $name | startswith("\\.env") or any(".env", ".env.local"; test("^(\($name))$")));

  def is_hidden_rg:
    (.[0] // "" | test("^(.*/)?rg$"))
    and (
      any(.[1:][]; . == "--hidden")
      or (rg_flags | contains("."))
      # -u twice means --no-ignore --hidden
      or ((rg_flags | [match("u"; "g")] | length) + (map(select(. == "--unrestricted")) | length) >= 2)
      or any(rg_values("g"; "i?glob"); picks_env_file)
      # The sh type covers .env, and all covers every type
      or any(rg_values("t"; "type"); . == "sh" or . == "all"));

  .tool_input.command // ""
  | if any(simple_commands[]; is_recursive_grep or is_hidden_rg) then
      {hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: "This search reads hidden files, so it can print secrets from a .env file. Use plain `rg <pattern> <path>`, which skips hidden files and whatever .gitignore lists. Add --no-ignore to include ignored files. To search a hidden folder such as .github, pass it as the path."
      }}
    else empty end
' <<<"$input"
