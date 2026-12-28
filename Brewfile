# Brewfile - Homebrew packages for this machine
# Install with: brew bundle --file=Brewfile

# Polyglot dev tool manager; supplies node, terraform, and global npm CLIs
# Referenced in: shell/.zshrc (mise activate), shell/.zprofile (shims), setup.sh (mise install)
brew "mise"

# Pretty, minimal, and fast ZSH prompt
# Referenced in: shell/.zshrc (prompt pure)
brew "pure"

# PostgreSQL client tools without the full server
# Referenced in: shell/.zshrc (libpq PATH)
brew "libpq"

# ZSH shell (newer than macOS built-in)
brew "zsh"

# Fish-like autosuggestions for ZSH
# Referenced in: shell/.zshrc (sourced from Homebrew)
brew "zsh-autosuggestions"

# Fish-like syntax highlighting for ZSH
# Referenced in: shell/.zshrc (sourced from Homebrew)
brew "zsh-syntax-highlighting"

# Lightweight JSON processor
# Referenced in: claude/settings.json (statusLine command), tests/settings-test.sh
brew "jq"

# Fast regex-based code search tool
# Referenced in: claude/hooks/skip-env-files-in-search.sh, tests/skip-env-files-in-search-test.sh
brew "ripgrep"

# Shell script linter; unpinned so a new release's checks surface new bugs
# Referenced in: scripts/check.sh
brew "shellcheck"

# GitHub CLI for PR, issue, and repo operations
brew "gh"

# Interactive process viewer
brew "htop"

# Wrapper around ping with colorful output
brew "prettyping"

# AWS command-line interface
brew "awscli"

# Google Cloud SQL Auth Proxy
brew "cloud-sql-proxy"

# Google Cloud CLI (gcloud, bq, gsutil)
# Referenced in: shell/.zshrc (PATH and completion), setup.sh (NumPy for its virtualenv)
# greedy: the cask claims to self-update but never does unprompted
cask "gcloud-cli", greedy: true

# Rex terminal (app, `rex` CLI on PATH, completions)
# Referenced in: setup.sh (rex skill setup, app-bundle fallback path),
# shell/.zshrc (REX_BIN_DIR PATH)
# No greedy: Rex updates itself, so brew only installs it on a new Mac. Skipped
# where Rex.app already exists (e.g. installed from Rex's DMG), since the cask
# would refuse to overwrite it and fail on every run.
cask "rex-app" unless File.exist?("/Applications/Rex.app")

# Monospaced font with programming ligatures
cask "font-fira-code"
