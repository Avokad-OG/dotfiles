# shellcheck shell=bash disable=SC2034
# keyd on Omarchy: Caps Lock as a hold layer — hjkl arrows, i Delete, y PageUp,
# u Home, o End, p PageDown — with Escape on tap. The config is linked from
# etc/keyd/default.conf and served by keyd.service.

feature_keyd_pacman=(
  keyd
)

# Validate the tracked config before it can become the live keyboard layout:
# keyd check exits non-zero on a bad file, and a bad keyd config can lock input.
keyd_validate_config() {
  if ! is_omarchy; then
    log_skip "keyd is a system service configured on Omarchy only"
    return 0
  fi

  if ! run_quietly keyd check "$DOTFILES_DIR/etc/keyd/default.conf"; then
    log_error "keyd check rejected etc/keyd/default.conf; /etc/keyd/default.conf was left unchanged"
    return 1
  fi

  log_ok "etc/keyd/default.conf is valid"
}

# /etc/keyd is root-owned, so the link is made through sudo; an existing file
# that is not the repo's symlink is never overwritten.
keyd_link_config() {
  if ! is_omarchy; then
    log_skip "keyd is a system service configured on Omarchy only"
    return 0
  fi

  ((${#SUDO[@]})) || prepare_sudo || return 1

  if ! link "$DOTFILES_DIR/etc/keyd/default.conf" /etc/keyd/default.conf system; then
    log_error "could not link /etc/keyd/default.conf"
    return 1
  fi
}

# enable --now is a no-op once the unit is enabled and running; the reload runs
# every time so a re-run after a config edit puts the new mapping in effect.
keyd_enable_service() {
  if ! is_omarchy; then
    log_skip "keyd is a system service configured on Omarchy only"
    return 0
  fi

  ((${#SUDO[@]})) || prepare_sudo || return 1

  if systemctl is-enabled --quiet keyd.service 2>/dev/null &&
    systemctl is-active --quiet keyd.service 2>/dev/null; then
    log_ok "keyd.service already enabled and active"
  else
    log_info "enabling and starting the keyd service"
    if ! run_quietly "${SUDO[@]}" systemctl enable --now keyd.service; then
      log_error "could not enable and start keyd.service"
      return 1
    fi
    log_ok "keyd.service enabled and started"
  fi

  if ! run_quietly "${SUDO[@]}" keyd reload; then
    log_error "keyd reload failed; inspect journalctl -eu keyd"
    return 1
  fi

  log_ok "keyd config reloaded"
}

feature_keyd_steps=(
  keyd_validate_config
  keyd_link_config
  keyd_enable_service
)
