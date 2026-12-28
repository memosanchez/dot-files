# Refuse Bash searches that can print secrets from a .env file. The Read deny
# rules in settings.json don't stop a search of the folder that holds one.

def quoted: "\"(?:\\\\.|[^\"\\\\])*\"|'[^']*'";

def reads_hidden_files:
  test(if startswith("rg") then "\\s(--hidden|-\\w*uu)" else "\\s-(\\w*[rR]|-recursive)" end);

def leaves_env_files_out:
  test("(\\s--exclude=|!)\\.env\\*")
  or (test("\\s--exclude=\\.env(\\s|$)") and test("\\s--exclude=\\.env\\.\\*"))
  or ([scan("\\s--include=\\S*")] | length > 0 and all(test("=(\\w|\\*\\.(?!env|local)[\\w{])")));

# Take each search out of the command, and join its quoted text into single words
select(any(
  .tool_input.command | gsub("\\\\\n"; " ")
  | scan("\\b(?:[ef]?grep|rg)\\s(?:[^|;&)\n\"']|\(quoted))*")
  | gsub("(?<text>\(quoted))"; .text[1:-1] | gsub("\\s"; "~"));
  reads_hidden_files and (leaves_env_files_out | not)
))
| {hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: "This search can print secrets from .env files, which are off limits. Use plain `rg <pattern> <path>`, or add --exclude='.env*' to grep. If you need to know what a .env file holds, ask the user."
  }}
