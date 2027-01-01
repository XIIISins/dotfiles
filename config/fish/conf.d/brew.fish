# Homebrew on PATH before anything checks `type -q`: Ghostty starts a non-login shell whose PATH
# lacks it, and conf.d runs before config.fish (the name sorts ahead of tool_theme.fish).
# config-osx.fish runs it again so brew stays ahead of the paths config.fish prepends.
test -x /opt/homebrew/bin/brew; and /opt/homebrew/bin/brew shellenv | source
