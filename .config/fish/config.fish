if status is-interactive
  if test -z "$NVIM"; and command -q fortune; and command -q cowsay; and command -q lolcat
    fortune -sa | cowsay | lolcat
  end
end

set -x EDITOR nvim
set -x FZF_DEFAULT_OPTS "-m --height 35% --layout=reverse"
set -x PYTHONDONTWRITEBYTECODE 1

set -x PATH $HOME/.local/bin $HOME/.cargo/bin $HOME/bin /home/linuxbrew/.linuxbrew/bin /home/linuxbrew/.linuxbrew/sbin $PATH

if status is-interactive
  command -q starship; and starship init fish | source
  command -q rbenv; and rbenv init - fish | source
  # Older fzf installs may already set up bindings in this function.
  if command -q fzf; and not functions -q fish_user_key_bindings
    fzf --fish 2>/dev/null | source
  end
end

function last_history_item
  echo $history[1]
end
abbr !! --position anywhere --function last_history_item
abbr pat bat -p
abbr L --position anywhere --set-cursor "% | bat"
abbr dt dotfiles
abbr gco git checkout

# Arkestr credentials
if test -f $HOME/.config/arkestr/env.fish
    source $HOME/.config/arkestr/env.fish
end
