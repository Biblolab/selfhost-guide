#!/usr/bin/env bash
set -Eeuo pipefail

PANGOLIN_DIR="${PANGOLIN_DIR:-/opt/pangolin}"
PANGOLIN_DIR="${PANGOLIN_DIR%/}"
DOCKHAND_DIR="/opt/dockhand"
PANGOLIN_NETWORK="pangolin_frontend"
PANGOLIN_INSTALLER_URL="https://static.pangolin.net/get-installer.sh"

if [[ -t 1 ]]; then
  BLUE='\033[0;34m'
  GREEN='\033[0;32m'
  YELLOW='\033[0;33m'
  RED='\033[0;31m'
  RESET='\033[0m'
else
  BLUE='' GREEN='' YELLOW='' RED='' RESET=''
fi

info() { printf '%s[info]%s %s\n' "$BLUE" "$RESET" "$*"; }
ok() { printf '%s[ok]%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '%s[!]%s %s\n' "$YELLOW" "$RESET" "$*"; }
die() { printf '%s[error]%s %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }

require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    die "run it with sudo: sudo bash $0"
  fi
}

require_interactive() {
  if [[ ! -t 0 ]]; then
    die "this script asks questions, so don't pipe it into bash. download it first:
  curl -fsSL https://raw.githubusercontent.com/Biblolab/selfhost-guide/main/install-script/pangolin-dockhand-install-script.sh -o /tmp/pangolin-dockhand-install-script.sh
  sudo bash /tmp/pangolin-dockhand-install-script.sh"
  fi
}

check_os() {
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    case "${ID:-}" in
      ubuntu|debian) info "detected ${PRETTY_NAME:-$ID}" ;;
      *) warn "this is made for ubuntu/debian, you're on ${PRETTY_NAME:-unknown}. continuing anyway." ;;
    esac
  else
    warn "couldn't read /etc/os-release, continuing anyway."
  fi
}

ensure_curl() {
  if command -v curl >/dev/null 2>&1; then return 0; fi
  info "curl is missing, installing it..."
  command -v apt-get >/dev/null 2>&1 || die "curl isn't installed and apt-get isn't here. install curl and run this again."
  apt-get update -y >/dev/null
  apt-get install -y curl >/dev/null || die "couldn't install curl."
}

install_docker() {
  info "installing docker..."
  curl -fsSL https://get.docker.com -o /tmp/get-docker.sh || die "couldn't download the docker install script."
  if ! sh /tmp/get-docker.sh; then
    rm -f /tmp/get-docker.sh
    die "docker install failed. look at the output above."
  fi
  rm -f /tmp/get-docker.sh
  systemctl enable --now docker >/dev/null 2>&1 || true
}

ensure_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    warn "docker isn't installed."
    read -r -p "install docker now? [Y/n] " answer || true
    case "${answer:-y}" in
      y|Y|yes|YES) install_docker ;;
      *) die "docker is needed for pangolin and dockhand. install it and run this again." ;;
    esac
  fi

  docker info >/dev/null 2>&1 || die "docker is installed but not running (or I can't reach it). try: sudo systemctl start docker"
  info "docker is running."

  if ! docker compose version >/dev/null 2>&1; then
    warn "the docker compose plugin is missing, trying to install it..."
    command -v apt-get >/dev/null 2>&1 || die "docker compose is missing and apt-get isn't here."
    apt-get update -y >/dev/null
    apt-get install -y docker-compose-plugin >/dev/null || die "couldn't install docker-compose-plugin."
  fi
  ok "docker + compose are ready."
}

handle_old_stack() {
  local compose_file=""
  local candidate
  for candidate in /opt/docker/docker-compose.yml /opt/docker/compose.yaml /opt/docker/compose.yml; do
    if [[ -f "$candidate" ]]; then
      compose_file="$candidate"
      break
    fi
  done
  [[ -n "$compose_file" ]] || return 0
  local running
  running="$(docker compose -f "$compose_file" ps -q 2>/dev/null || true)"
  [[ -n "$running" ]] || return 0

  warn "there's a running stack in /opt/docker ($compose_file). it takes ports 80/443 and could clash with the new container names."
  read -r -p "stop /opt/docker before continuing? [y/N] " answer || true
  case "${answer:-n}" in
    y|Y|yes|YES)
      info "stopping /opt/docker..."
      (cd /opt/docker && docker compose -f "$compose_file" down) || die "couldn't stop /opt/docker."
      ok "old stack stopped."
      ;;
    *)
      warn "leaving /opt/docker running. pangolin will probably fail to bind ports 80/443."
      ;;
  esac
}

check_ports() {
  command -v ss >/dev/null 2>&1 || return 0
  local port listeners
  listeners="$(ss -ltnH 2>/dev/null | awk '{print $4}' || true)"
  for port in 80 443; do
    if grep -Eq "[:.]${port}$" <<<"$listeners"; then
      die "port ${port} is already in use. stop whatever is using it and run this again."
    fi
  done
}

find_pangolin_compose() {
  local file
  for file in "$PANGOLIN_DIR/docker-compose.yml" "$PANGOLIN_DIR/compose.yaml" "$PANGOLIN_DIR/compose.yml"; do
    if [[ -f "$file" ]]; then
      PANGOLIN_COMPOSE="$file"
      return 0
    fi
  done
  PANGOLIN_COMPOSE=""
  return 1
}

pangolin_is_running() {
  [[ -n "${PANGOLIN_COMPOSE:-}" ]] || return 1
  docker network inspect "$PANGOLIN_NETWORK" >/dev/null 2>&1 || return 1
  local services
  services="$(docker compose -f "$PANGOLIN_COMPOSE" ps --services --status running 2>/dev/null || true)"
  local service
  for service in pangolin gerbil traefik; do
    grep -qx "$service" <<<"$services" || return 1
  done
  return 0
}

wait_for_pangolin() {
  info "waiting for pangolin to come up..."
  local cid health
  for _ in $(seq 1 80); do
    if pangolin_is_running; then
      cid="$(docker compose -f "$PANGOLIN_COMPOSE" ps -q pangolin 2>/dev/null | head -n1 || true)"
      if [[ -n "$cid" ]]; then
        health="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$cid" 2>/dev/null || echo none)"
        if [[ "$health" == "healthy" || "$health" == "none" ]]; then
          return 0
        fi
      else
        return 0
      fi
    fi
    sleep 3
  done
  return 1
}

run_pangolin_installer() {
  info "pangolin isn't installed yet, starting the official installer."
  say_installer_notes
  local workdir rc
  workdir="$(mktemp -d /tmp/pangolin-installer.XXXXXX)"
  info "downloading the official installer..."
  if ! (cd "$workdir" && curl -fsSL "$PANGOLIN_INSTALLER_URL" | bash); then
    rm -rf "$workdir"
    die "couldn't download or run the official pangolin installer script."
  fi
  if [[ ! -f "$workdir/installer" ]]; then
    rm -rf "$workdir"
    die "the official installer didn't create ./installer. check your connection and try again."
  fi
  chmod +x "$workdir/installer" 2>/dev/null || true

  info "running the official installer now. use $PANGOLIN_DIR when it asks where to install."
  set +e
  (cd "$workdir" && ./installer)
  rc=$?
  set -e
  if [[ "$rc" -ne 0 ]]; then
    rm -rf "$workdir"
    die "the pangolin installer exited with code $rc. run this again when you're ready."
  fi

  if [[ -f "$PANGOLIN_DIR/docker-compose.yml" || -f "$PANGOLIN_DIR/compose.yaml" || -f "$PANGOLIN_DIR/compose.yml" ]]; then
    rm -rf "$workdir"
  else
    warn "installer finished but I can't find a compose file in $PANGOLIN_DIR."
    warn "the installer files are still in $workdir"
    read -r -p "if you picked another directory, type it here (or leave empty to stop): " alt_dir || true
    if [[ -n "${alt_dir:-}" ]]; then
      PANGOLIN_DIR="${alt_dir%/}"
      find_pangolin_compose || die "still can't find a compose file in $PANGOLIN_DIR. check where pangolin went and run this again."
    else
      die "couldn't find the pangolin install directory."
    fi
  fi
}

say_installer_notes() {
  printf '\n'
  printf 'a couple things for the official installer:\n'
  printf '  - directory: %s\n' "$PANGOLIN_DIR"
  printf '  - enterprise: yes (free for personal use)\n'
  printf '  - postgresql: no\n'
  printf '  - base domain: your domain, like example.com\n'
  printf '  - dashboard: pangolin.example.com (or whatever you want)\n'
  printf '  - email: your email for lets encrypt\n'
  printf '  - gerbil: yes\n'
  printf '  - smtp: no (unless you want it)\n'
  printf '  - ipv6: no (unless you know you need it)\n'
  printf '  - geo-block: yes\n'
  printf '  - docker: yes\n'
  printf '\n'
}

get_dashboard_url() {
  local file="$PANGOLIN_DIR/config/config.yml"
  local line=""
  if [[ -f "$file" ]]; then
    line="$(grep -E '^[[:space:]]*dashboard_url:' "$file" | head -n1 || true)"
    line="${line#*:}"
    line="${line%%#*}"
    line="${line//\"/}"
    line="${line//\'/}"
    line="$(printf '%s' "$line" | xargs 2>/dev/null || true)"
  fi
  printf '%s' "$line"
}

setup_complete() {
  local dashboard="${1:-}" body=""
  [[ -n "$dashboard" ]] || return 1
  command -v curl >/dev/null 2>&1 || return 1
  body="$(curl -fsS --max-time 5 "${dashboard%/}/api/v1/auth/initial-setup-complete" 2>/dev/null || true)"
  grep -Eq '"complete"[[:space:]]*:[[:space:]]*true' <<<"$body"
}

wait_for_first_run_setup() {
  local dashboard="${1:-}"
  if setup_complete "$dashboard"; then
    ok "pangolin first-run setup is already done."
    return 0
  fi

  printf '\n'
  printf 'pangolin is up. finish its first-run setup before dockhand:\n'
  if [[ -n "$dashboard" ]]; then
    printf '  open: %s\n' "$dashboard"
    printf '  or use Pangodroid with that url\n'
  else
    printf '  open your pangolin dashboard, or use Pangodroid\n'
  fi
  printf '  paste the setup token, make the admin account, an org and a Local site (call it VPS).\n'
  printf '\n'
  read -r -p "press enter when you're done with pangolin setup... " _ || true

  if ! setup_complete "$dashboard"; then
    warn "I couldn't confirm first-run setup from here. the dashboard might not be reachable yet or setup isn't finished. continuing anyway, just make sure it's done before you expose dockhand."
  else
    ok "pangolin first-run setup detected."
  fi
}

detect_timezone() {
  local tz=""
  tz="$(readlink -f /etc/localtime 2>/dev/null | sed -n 's#.*/zoneinfo/##p' || true)"
  if [[ -z "$tz" && -r /etc/timezone ]]; then
    tz="$(tr -d '\r\n' < /etc/timezone)"
  fi
  printf '%s' "${tz:-UTC}"
}

install_and_start_dockhand() {
  docker network inspect "$PANGOLIN_NETWORK" >/dev/null 2>&1 || die "docker network '$PANGOLIN_NETWORK' doesn't exist. finish pangolin first."

  if [[ -f "$DOCKHAND_DIR/docker-compose.yml" ]]; then
    info "$DOCKHAND_DIR/docker-compose.yml already exists, leaving it alone."
  else
    update_or_create_dockhand
  fi

  info "starting dockhand..."
  if ! (cd "$DOCKHAND_DIR" && docker compose up -d); then
    die "dockhand didn't start. check: cd $DOCKHAND_DIR && docker compose logs --tail 50"
  fi

  info "waiting for dockhand to come up..."
  local networks
  for _ in $(seq 1 30); do
    networks="$(docker inspect -f '{{json .NetworkSettings.Networks}}' dockhand 2>/dev/null || true)"
    if [[ "$(docker inspect -f '{{.State.Running}}' dockhand 2>/dev/null || true)" == "true" ]] \
      && [[ "$(docker inspect -f '{{.State.Running}}' socket-proxy 2>/dev/null || true)" == "true" ]] \
      && grep -q "$PANGOLIN_NETWORK" <<<"$networks"; then
      ok "dockhand is up."
      return 0
    fi
    sleep 2
  done
  die "dockhand didn't come up in time. check: cd $DOCKHAND_DIR && docker compose logs --tail 50"
}

update_or_create_dockhand() {
  local target_user="${SUDO_USER:-root}"
  if ! getent passwd "$target_user" >/dev/null 2>&1; then
    target_user="root"
  fi
  local target_group
  target_group="$(id -gn "$target_user")"
  local detected_tz
  detected_tz="$(detect_timezone)"

  info "writing $DOCKHAND_DIR/docker-compose.yml"
  install -d -o "$target_user" -g "$target_group" "$DOCKHAND_DIR" || die "couldn't create $DOCKHAND_DIR."
  install -d -o "$target_user" -g "$target_group" "$DOCKHAND_DIR/data" || die "couldn't create $DOCKHAND_DIR/data."

  cat > "$DOCKHAND_DIR/docker-compose.yml" <<YAML
services:
  socket-proxy:
    image: tecnativa/docker-socket-proxy
    container_name: socket-proxy
    restart: unless-stopped
    environment:
      - CONTAINERS=1
      - IMAGES=1
      - NETWORKS=1
      - VOLUMES=1
      - EVENTS=1
      - POST=1
      - DELETE=1
      - INFO=1
      - SYSTEM=1
      - ALLOW_START=1
      - ALLOW_STOP=1
      - ALLOW_RESTARTS=1
      - EXEC=1
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
    networks: [socket-proxy]

  dockhand:
    image: fnsys/dockhand:latest
    container_name: dockhand
    restart: unless-stopped
    depends_on: [socket-proxy]
    expose: [3000]
    volumes:
      - /opt/dockhand/data:/opt/dockhand/data
    environment:
      - DOCKER_HOST=tcp://socket-proxy:2375
      - DATA_DIR=/opt/dockhand/data
      - TZ=${detected_tz}
    networks: [socket-proxy, pangolin_frontend]

networks:
  socket-proxy:
    internal: true
  pangolin_frontend:
    external: true
YAML
  chown "$target_user:$target_group" "$DOCKHAND_DIR/docker-compose.yml" 2>/dev/null || true
  ok "wrote dockhand compose file with timezone $detected_tz."
}

get_base_domain() {
  local file="$PANGOLIN_DIR/config/config.yml"
  local line=""
  if [[ -f "$file" ]]; then
    line="$(grep -E '^[[:space:]]*base_domain:' "$file" | head -n1 || true)"
    line="${line#*:}"
    line="${line%%#*}"
    line="${line//\"/}"
    line="${line//\'/}"
    line="$(printf '%s' "$line" | xargs 2>/dev/null || true)"
  fi
  printf '%s' "$line"
}

print_next_steps() {
  local dashboard="${1:-}"
  local domain
  domain="$(get_base_domain)"

  printf '\n'
  ok "all done. here's the last bit:"
  printf '\n'
  printf '1) expose dockhand in pangolin (or do this in Pangodroid -> Resources -> add):\n'
  printf '   name:      dockhand\n'
  printf '   subdomain: dockhand\n'
  if [[ -n "$domain" ]]; then
    printf '   domain:    %s\n' "$domain"
    printf '   url after: https://dockhand.%s\n' "$domain"
  else
    printf '   domain:    your domain\n'
  fi
  printf '   target:    dockhand:3000\n'
  printf '   auth:      on\n'
  printf '\n'
  printf '2) dockhand settings -> environments -> add:\n'
  printf '   name:        VPS\n'
  printf '   connection:  direct\n'
  printf '   host:        socket-proxy\n'
  printf '   port:        2375\n'
  printf '   also tick scheduled update check + automatic image pruning\n'
  printf '\n'
  printf '3) dockhand -> profile -> api tokens -> generate a token and copy the dh_... value.\n'
  printf '\n'
  printf '4) open Dockdroid, connect with your dockhand url + token, then add apps from Templates or Import from GitHub.\n'
  if [[ -n "$dashboard" ]]; then
    printf '\npangolin dashboard: %s\n' "$dashboard"
  fi
  printf '\n'
}

main() {
  printf '\npangolin + dockhand setup\n'
  printf '-------------------------\n'
  require_root
  require_interactive
  check_os
  ensure_curl
  ensure_docker

  if find_pangolin_compose; then
    info "pangolin is already in $PANGOLIN_DIR, skipping the installer."
  else
    handle_old_stack
    check_ports
    run_pangolin_installer
    find_pangolin_compose || die "couldn't find the pangolin compose file after install."
  fi

  if ! pangolin_is_running; then
    info "starting existing pangolin stack..."
    (cd "$(dirname "$PANGOLIN_COMPOSE")" && docker compose -f "$PANGOLIN_COMPOSE" up -d) \
      || die "couldn't start pangolin. check: docker compose -f $PANGOLIN_COMPOSE logs --tail 50"
  fi

  if ! wait_for_pangolin; then
    docker compose -f "$PANGOLIN_COMPOSE" ps 2>/dev/null || true
    die "pangolin didn't become healthy in time. check: docker compose -f $PANGOLIN_COMPOSE logs --tail 50"
  fi
  ok "pangolin is running."

  local dashboard
  dashboard="$(get_dashboard_url)"
  wait_for_first_run_setup "$dashboard"

  install_and_start_dockhand
  print_next_steps "$dashboard"
}

main "$@"
