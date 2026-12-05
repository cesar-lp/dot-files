if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# The following lines were added by Docker Desktop to add commands to your PATH.
[ -d "$HOME/.docker/bin" ] && export PATH="$PATH:$HOME/.docker/bin"
# End of Docker Desktop section.
