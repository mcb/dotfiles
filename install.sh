#!/usr/bin/env bash

dotfiles_dir="$HOME/.dotfiles"
template_dir="$dotfiles_dir/templates"

#=============
# Clean all existing resources
#=============

# Remove symlinks only. Real files/directories are left alone so existing
# local configuration is never deleted.
Cleanup()
{
  echo "Removing existing symlinks"

  # ~/.vim and ~/.vimrc are listed only to clear links from older versions.
  # Vim reads ~/.config/vim/vimrc itself, but only if neither of them exists.
  for f in ~/.vim ~/.vimrc ~/.zsh ~/.zshrc ~/.config; do
    if [ -L "$f" ]; then
      rm "$f"
    elif [ -e "$f" ]; then
      echo "Skipping $f: not a symlink"
    fi
  done
}

#=============
# Create symlinks in the home folder
#=============

# link <source> <destination>
# An existing real file/directory is moved aside instead of being linked into
# or overwritten. -n stops ln from descending into an existing directory link.
link()
{
  local src="$1" dest="$2"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    local backup="$dest.bak.$(date +%Y%m%d%H%M%S)"
    echo "Moving existing $dest to $backup"
    mv "$dest" "$backup"
  fi
  ln -sfn "$src" "$dest"
}

Symlink()
{
  echo "Creating all symlinks"
  link "$dotfiles_dir/zsh" ~/.zsh
  link "$dotfiles_dir/zshrc" ~/.zshrc
  link "$dotfiles_dir/config" ~/.config
}

#=============
# Create personalized git and jj config
#=============

# render_template <template> <destination>
# Substitutes only the listed variables, so other $ strings stay untouched.
render_template()
{
  local template="$1" dest="$2" answer
  if [ -e "$dest" ]; then
    read -r -p "$dest exists. Overwrite? [y/N] " answer
    case "$answer" in
      [yY]*) ;;
      *) echo "Keeping existing $dest"; return;;
    esac
  fi
  mkdir -p "$(dirname "$dest")"
  envsubst '$name $id $username $HOME' < "$template" > "$dest"
}

Vcs()
{
  if ! command -v envsubst > /dev/null 2>&1; then
    echo "envsubst not found. Install gettext (macports) or gettext-base (apt)."
    exit 1
  fi

  echo "Personalizing your jj/git(hub) experience"
  read -r -p "Your Full Name: " name
  read -r -p "Your Github ID: " id
  read -r -p "Your Github Username: " username

  export name id username

  # git config goes to the XDG location, which git merges with ~/.gitconfig,
  # so an employer-managed ~/.gitconfig cannot overwrite it.
  # ~/.config is a symlink into the repo; both files are listed in .gitignore.
  render_template "$template_dir/gitconfig" ~/.config/git/config
  render_template "$template_dir/jjconfig" ~/.config/jj/config.toml
}

#=============
# Install packages
#=============

Packages()
{
  local package_path package_command wp list pkgs=() p

  if [[ "$OSTYPE" == "darwin"* ]]; then
    package_path='ports'
    package_command=(sudo port install)
  elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    package_path='apt'
    package_command=(sudo apt install -y)
  else
    echo "Unknown OS."
    exit 1
  fi

  echo "Installing listed packages based on profile. Do you want to use this computer for work or private? Please type in the number of the option."
  select wp in "Work" "Private"; do
    case $wp in
      Work ) list="$dotfiles_dir/$package_path/packages.work"; break;;
      Private ) list="$dotfiles_dir/$package_path/packages.private"; break;;
    esac
  done

  # one name per line; blank lines and # comments are ignored
  while IFS= read -r p; do
    [[ -z "$p" || "$p" == \#* ]] || pkgs+=("$p")
  done < "$list"

  "${package_command[@]}" "${pkgs[@]}"
}

Help()
{
  echo "Usage:"
  echo
  echo "-h   Print this help"
  echo "-a   Perform all setup steps (remove links, symlinks, packages, git/jj config)"
  echo "-g   Set up personalised git/jj config"
  echo "-p   Install packages from list"
  echo "-r   Remove existing symlinks"
  echo "-l   Set up symlinks"
  echo
}

while getopts ":hagprl" option; do
   case $option in
      h) # display Help
         Help
         exit;;
      a) # perform all actions
         Cleanup
         Symlink
         Packages
         Vcs
         exit;;
      g) # Set up git/jj
         Vcs
         exit;;
      p) # Set up Packages
         Packages
         exit;;
      r) # Remove existing symlinks
         Cleanup
         exit;;
      l) # Symlink creation
         Symlink
         exit;;
     \?) # Invalid option
         echo "Error: Invalid option"
         Help
         exit 1;;
   esac
done

Help
