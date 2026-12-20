#!/usr/bin/env bash
# Usage: ./apply.sh [switch|update|gc]
#   switch (default): macOS -> darwin-rebuild switch (packages, brew, App Store, macOS settings)
#                     Linux -> build packages into ~/.local/share/nix-tools
#   update:           bump inputs in flake.lock, switch, upgrade brew, then gc
#   gc:               delete generations older than 30 days and everything in /nix/store nothing uses
set -euo pipefail

CONFIG_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$CONFIG_DIR")"
OUT_LINK="$HOME/.local/share/nix-tools"
NIX=(nix --extra-experimental-features "nix-command flakes")

# stow packages (top-level folders of the repo) linked into $HOME on every apply
STOW_COMMON=(profile zsh fish starship tmux nvim lazygit tuios yazi)
STOW_MAC=(bash bat git claude flashspace hammerspoon karabiner-elements neru omniwm vorssaint wezterm zellij)
# top-level folders that are not stow packages
STOW_SKIP=(archive install mac-server macbook nix scripts)

ensure_homebrew() {
  # nix-darwin's homebrew module needs brew to exist; it does not install it
  [ -x /opt/homebrew/bin/brew ] || [ -x /usr/local/bin/brew ] && return
  echo "Homebrew not found, installing it..."
  # installer runs as the user and needs cached sudo in NONINTERACTIVE mode
  sudo -v
  # Apple's curl: it goes through the VPN, nix's curl does not
  NONINTERACTIVE=1 /bin/bash -c "$(/usr/bin/curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
}

restow() {
  local stow="$1"; shift
  # -R also removes links to files deleted from the repo
  # README.md: some installations already have a local ~/.hammerspoon/README.md
  "$stow" -R -d "$REPO_DIR" -t "$HOME" --ignore='README\.md' --ignore='\.DS_Store' --ignore='^tests$' "$@"
}

stow_all() {
  restow "$@"
  echo "Stowed: ${*:2}"

  # warn about new top-level folders that are in no list, so nothing is missed
  local dir name
  for dir in "$REPO_DIR"/*/; do
    name="$(basename "$dir")"
    case " ${STOW_COMMON[*]} ${STOW_MAC[*]} ${STOW_SKIP[*]} " in
      *" $name "*) ;;
      *) echo "WARNING: '$name' is not in STOW_COMMON/STOW_MAC/STOW_SKIP in apply.sh" >&2 ;;
    esac
  done
}

ensure_wezterm_plugins() {
  # wezterm 20240203 can't fetch plugins over https itself, so wezterm.lua loads a local clone
  local dir="$HOME/.local/share/wezterm-plugins/wezterm-cmdpicker"
  [ -d "$dir/.git" ] && return
  mkdir -p "$(dirname "$dir")"
  git clone https://github.com/abidibo/wezterm-cmdpicker "$dir"
}

switch_darwin() {
  # Both Macs intentionally use the same shared configuration.
  local flake="$CONFIG_DIR#AmirMac"
  local primary_user tools=/run/current-system/sw/bin
  primary_user="$(id -un)"

  # App Store apps are slow and need an App Store sign-in, so ask (default: skip)
  local mas=0 answer
  if [ -t 0 ]; then
    read -r -p "Install App Store apps too? [y/N] " answer
    case "$answer" in [yY]*) mas=1 ;; esac
  fi
  if [ ! -x "$tools/stow" ] || [ ! -x "$tools/darwin-rebuild" ]; then
    # Build first so a fresh Mac can check for conflicts before activation, too.
    NIX_PRIMARY_USER="$primary_user" NIX_MAS_APPS="$mas" "${NIX[@]}" build --impure "$CONFIG_DIR#darwinConfigurations.AmirMac.system" --out-link "$stage/system"
    tools="$stage/system/sw/bin"
  fi
  restow "$tools/stow" --simulate "${STOW_COMMON[@]}" "${STOW_MAC[@]}"
  ensure_homebrew
  sudo env "NIX_PRIMARY_USER=$primary_user" "NIX_MAS_APPS=$mas" "$tools/darwin-rebuild" switch --impure --flake "$flake"

  # packages now live in /run/current-system/sw; drop the old buildEnv link
  [ -L "$OUT_LINK" ] && rm "$OUT_LINK"

  stow_all /run/current-system/sw/bin/stow "${STOW_COMMON[@]}" "${STOW_MAC[@]}"
  ensure_wezterm_plugins
  "$REPO_DIR/macbook/setup-home-server-hosts.sh"
}

switch_linux() {
  "${NIX[@]}" build "$CONFIG_DIR#default" --out-link "$stage/packages"
  restow "$stage/packages/bin/stow" --simulate "${STOW_COMMON[@]}"
  "${NIX[@]}" build "$(readlink "$stage/packages")" --out-link "$OUT_LINK"
  stow_all "$OUT_LINK/bin/stow" "${STOW_COMMON[@]}"
  echo "Nix packages applied: $(readlink "$OUT_LINK")"
}

switch() (
  stage="$(mktemp -d)"
  trap 'rm -rf -- "$stage"' EXIT
  mkdir -p "$HOME/.config/nix" "$HOME/.local/share"
  local nix_conf="$HOME/.config/nix/nix.conf"
  if [ ! -e "$nix_conf" ] && [ ! -L "$nix_conf" ]; then
    ln -s "$CONFIG_DIR/nix.conf" "$nix_conf"
  fi

  if [ "$(uname)" = Darwin ]; then switch_darwin; else switch_linux; fi
)

gc() {
  # old generations first (keeps 30 days of rollback), then unreferenced store paths
  if [ "$(uname)" = Darwin ]; then
    sudo nix-collect-garbage --delete-older-than 30d
  else
    nix-collect-garbage --delete-older-than 30d
  fi
  du -sh /nix/store 2>/dev/null || true
}

case "${1:-switch}" in
  switch) switch ;;
  update)
    "${NIX[@]}" flake update --flake "$CONFIG_DIR"
    switch
    [ "$(uname)" = Darwin ] && brew update && brew upgrade
    gc
    ;;
  gc) gc ;;
  *)
    echo "usage: $0 [switch|update|gc]" >&2
    exit 1
    ;;
esac
