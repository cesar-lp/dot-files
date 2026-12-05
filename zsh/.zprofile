# Homebrew. .zshrc keeps this cache fresh; run brew only if it isn't there yet.
_brew_env="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/brew-shellenv.zsh"
if [ -s "$_brew_env" ]; then
  . "$_brew_env"
elif [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi
unset _brew_env

# The following lines were added by Docker Desktop to add commands to your PATH.
[ -d "$HOME/.docker/bin" ] && export PATH="$PATH:$HOME/.docker/bin"
# End of Docker Desktop section.
