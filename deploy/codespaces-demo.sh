#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
action="${1:-start}"

if [[ -z "${CODESPACE_NAME:-}" ]]; then
  echo "Hay chay script nay trong terminal GitHub Codespaces." >&2
  exit 1
fi

for tool in docker curl openssl; do
  command -v "$tool" >/dev/null || { echo "Thieu cong cu: $tool. Hay rebuild Codespace." >&2; exit 1; }
done
docker info >/dev/null
docker compose version >/dev/null

export DEMO_ORIGIN="https://${CODESPACE_NAME}-8081.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
demo_env=".env.codespaces"

if [[ "$action" == resume && ! -f "$demo_env" ]]; then
  echo "Lan dau: chay bash deploy/codespaces-demo.sh de build va tao du lieu demo."
  exit 0
fi
if [[ "$action" != start && ! -f "$demo_env" ]]; then
  echo "Thieu .env.codespaces. Dung start cho lan dau; khong tao lai secrets tren database cu." >&2
  exit 1
fi

# Giữ nguyên secrets khi chạy lại, vì database/model nằm trên Docker volumes.
if [[ "$action" == start && ! -e "$demo_env" ]]; then
  umask 077
  {
    echo "# Demo only. Do not commit or share this file."
    echo "SA_PASSWORD=Sa_$(openssl rand -hex 20)!"
    echo "DB_PASSWORD=Db_$(openssl rand -hex 20)!"
    echo "JWT_SECRET=$(openssl rand -hex 32)"
    echo "DEMO_ADMIN_PASSWORD=Admin_$(openssl rand -hex 10)!"
    echo "DEMO_MANAGER_PASSWORD=Manager_$(openssl rand -hex 10)!"
    echo "DEMO_STAFF_PASSWORD=Staff_$(openssl rand -hex 10)!"
  } > "$demo_env"
fi
chmod 600 "$demo_env"

compose=(docker compose --project-name smart-inventory-demo --env-file "$demo_env"
  -f docker-compose.yml -f deploy/compose.codespaces.yml)

diagnose() {
  echo "Demo chua san sang. Kiem tra logs (giu thong tin noi bo, khong chia se cong khai):" >&2
  echo "bash deploy/codespaces-demo.sh logs" >&2
}
trap diagnose ERR

run_check() {
  local password base
  password=$(sed -n 's/^DEMO_ADMIN_PASSWORD=//p' "$demo_env")
  [[ -n "$password" ]] || { echo "Thieu mat khau admin trong env." >&2; return 1; }
  base="${DEMO_BASE_URL:-http://frontend}"
  DEMO_ADMIN_PASSWORD="$password" DEMO_BASE_URL="$base" "${compose[@]}" exec -T \
    -e DEMO_ADMIN_PASSWORD -e DEMO_BASE_URL -e DEMO_ORIGIN \
    ai-service python /opt/demo/demo_smoke.py "$@"
}

case "$action" in
  stop)
    "${compose[@]}" stop
    exit 0
    ;;
  logs)
    "${compose[@]}" logs --tail=100 mssql db-init ai-service backend frontend
    exit 0
    ;;
  status)
    "${compose[@]}" ps -a
    exit 0
    ;;
  check)
    run_check
    exit 0
    ;;
  check-public)
    DEMO_BASE_URL="$DEMO_ORIGIN" run_check
    exit 0
    ;;
  verify)
    run_check --exercise-reorder
    exit 0
    ;;
  resume)
    "${compose[@]}" up -d --wait --wait-timeout 360
    run_check
    exit 0
    ;;
  backup)
    umask 077
    backup_dir=".demo-backups/$(date -u +%Y%m%dT%H%M%SZ)"
    mkdir -p "$backup_dir"
    "${compose[@]}" exec -T mssql bash -c \
      'export SQLCMDPASSWORD="$MSSQL_SA_PASSWORD"; /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -b -Q "BACKUP DATABASE smart_inventory TO DISK = '\''/var/opt/mssql/data/demo_backup.bak'\'' WITH COPY_ONLY, INIT, CHECKSUM"'
    "${compose[@]}" cp mssql:/var/opt/mssql/data/demo_backup.bak "$backup_dir/database.bak"
    "${compose[@]}" exec -T ai-service tar -czf - -C /models . > "$backup_dir/models.tar.gz"
    cp -- "$demo_env" "$backup_dir/.env.codespaces"
    git rev-parse HEAD > "$backup_dir/source-revision.txt"
    (cd "$backup_dir" && sha256sum database.bak models.tar.gz .env.codespaces source-revision.txt > SHA256SUMS.txt)
    echo "Backup rieng tu: $backup_dir. Tai ve laptop truoc khi xoa Codespace; co chua secrets, khong upload cong khai."
    exit 0
    ;;
  start) ;;
  *) echo "Cach dung: bash deploy/codespaces-demo.sh [start|resume|stop|status|logs|check|check-public|verify|backup]" >&2; exit 1 ;;
esac

# Build lần lượt để tránh Maven, npm và pip tranh RAM trong Codespace.
"${compose[@]}" --parallel 1 build
"${compose[@]}" up -d --wait --wait-timeout 360

echo "Dang doi backend/Flyway/tai khoan demo (toi da 5 phut)..."
ready=false
for ((attempt=0; attempt<60; attempt++)); do
  if curl --fail --silent --max-time 5 http://localhost:8081/api/auth/providers >/dev/null; then
    ready=true
    break
  fi
  sleep 5
done
if [[ "$ready" != true ]]; then
  diagnose
  exit 1
fi

# DevDataSeeder hoàn thành trước khi seed SQL sử dụng user admin.
# Kiểm tra bằng đăng nhập, không chỉ dựa vào cổng HTTP đã mở.
admin_password=$(sed -n 's/^DEMO_ADMIN_PASSWORD=//p' "$demo_env")
login_ready=false
for ((attempt=0; attempt<30; attempt++)); do
  if printf '{"usernameOrEmail":"admin","password":"%s"}' "$admin_password" |
    curl --fail --silent --max-time 5 -H 'Content-Type: application/json' \
      --data-binary @- http://localhost:8081/api/auth/login >/dev/null; then
    login_ready=true
    break
  fi
  sleep 5
done
unset admin_password
if [[ "$login_ready" != true ]]; then
  echo "Khong dang nhap duoc admin. Neu DB da co tai khoan cu, dung mat khau cu; sua env khong doi mat khau user da ton tai." >&2
  exit 1
fi

"${compose[@]}" --profile tools run --rm --no-deps db-seed
run_check --exercise-reorder

echo
echo "Demo san sang: $DEMO_ORIGIN"
echo "Mo file .env.codespaces de xem mat khau:"
echo "  admin  -> DEMO_ADMIN_PASSWORD"
echo "  tester -> DEMO_MANAGER_PASSWORD"
echo "  staff  -> DEMO_STAFF_PASSWORD"
echo "Trong tab PORTS: 8081 -> Port Visibility -> Public de hoi dong truy cap."
echo "Ket thuc buoi demo: Stop Codespace tren GitHub de dung tinh gio compute."
