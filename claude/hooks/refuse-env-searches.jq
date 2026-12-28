# Refuse Bash searches that can print secrets from a .env file. The Read deny
# rules in settings.json don't stop a search of the folder that holds one.

def reads_hidden_files:
  if .[0] == "rg" then any(.[]; test("^(--hidden|-\\w*uu)"))
  else any(.[]; test("^-(\\w*[rR]|-recursive)")) end;

def leaves_env_files_out:
  any(.[]; test("^--exclude=\\.env\\*|!\\.env\\*"))
  or (index("--exclude=.env") and index("--exclude=.env.*"))
  or (map(select(startswith("--include="))) | length > 0 and all(.[]; test("=\\*\\.(?!env|local)[\\w{]")));

# Split the command into its searches, and each search into words without quotes
[ .tool_input.command // "" | gsub("\\\\\n"; " ")
  | scan("\\b(?:[ef]?grep|rg)\\b(?:[^|;&)\n\"']|\"(?:\\\\.|[^\"\\\\])*\"|'[^']*')*")
  | gsub("(?<quoted>\"(\\\\.|[^\"\\\\])*\"|'[^']*')"; .quoted[1:-1] | gsub("\\s"; "_"))
  | [splits("\\s+")]
  | select(reads_hidden_files and (leaves_env_files_out | not))
]
| select(length > 0)
| {hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: "This search can print secrets from .env files, which are off limits. Use plain `rg <pattern> <path>`, or add --exclude='.env*' to grep. If you need to know what a .env file holds, ask the user."
  }}
