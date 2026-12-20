#!/usr/bin/env bash
set -euo pipefail

HOSTS=(sinixt turnix home-server)
ROOTS_DIR="${HOME}/nix-gc-roots"
KEEP_RUNS=10
RUN_ID="${FORGEJO_RUN_NUMBER:-manual-$(date +%Y%m%d-%H%M%S)}"
SKIP_UPDATE=false

for arg in "$@"; do
  case "$arg" in
    --skip-update) SKIP_UPDATE=true ;;
    *) echo "Unknown argument: $arg" >&2; exit 1 ;;
  esac
done

log() {
  printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
}

if [[ "$SKIP_UPDATE" == "false" ]]; then
  log "Updating flake inputs..."
  nix flake update
else
  log "Skipping flake update (--skip-update)"
fi

log "Running nix flake check..."
nix flake check --option eval-cache false

mkdir -p "$ROOTS_DIR"
TARGETS=()
mkdir -p "$ROOTS_DIR"
TARGETS=()
for host in "${HOSTS[@]}"; do
  TARGETS+=(".#nixosConfigurations.${host}.config.system.build.toplevel")
done

log "Building hosts: ${HOSTS[*]}"
nix build \
  --option eval-cache false \
  --out-link "${ROOTS_DIR}/run-${RUN_ID}" \
  "${TARGETS[@]}"

log "Pruning old GC roots (keeping latest ${KEEP_RUNS})..."
mapfile -t OLD_RUNS < <(
  find "$ROOTS_DIR" -maxdepth 1 -type l -name 'run-*' -printf '%T@ %f\n' \
    | sort -rn \
    | awk '{ sub(/-[0-9]+$/, "", $2); if (!seen[$2]++) print $2 }' \
    | tail -n +"$((KEEP_RUNS + 1))"
)

for prefix in "${OLD_RUNS[@]}"; do
  rm -f "${ROOTS_DIR}/${prefix}" "${ROOTS_DIR}/${prefix}-"*
done

log "Running CVE report..."
nix run --inputs-from . nixpkgs#vulnix -- "${ROOTS_DIR}/run-${RUN_ID}"* || true

log "Done."
