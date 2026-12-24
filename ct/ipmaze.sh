#!/usr/bin/env bash
_CS_DEFAULT_URL="https://raw.githubusercontent.com/community-scripts/DevScripts/main"
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")

# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/amaze-labs/IPMaze

APP="IPMaze"
var_tags="${var_tags:-network;ipam}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-4096}"
var_disk="${var_disk:-8}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_arm64="${var_arm64:-yes}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/ipmaze ]]; then
    msg_error "No IPMaze Installation Found!"
    exit
  fi

  if check_for_gh_release "ipmaze" "amaze-labs/IPMaze"; then
    msg_info "Stopping IPMaze"
    systemctl stop ipmaze
    msg_ok "Stopped IPMaze"

    if [[ -f /opt/ipmaze-data/database.db ]]; then
      cp -a /opt/ipmaze-data/database.db /opt/ipmaze-data/database.db.bak
    fi

    CLEAN_INSTALL=1 fetch_and_deploy_gh_release "ipmaze" "amaze-labs/IPMaze" "tarball"

    msg_info "Building IPMaze"
    cd /opt/ipmaze/frontend
    $STD npm ci
    $STD npm run build
    cd /opt/ipmaze/backend
    $STD uv sync --frozen --no-dev --no-install-project
    sed -i "s/^APP_VERSION=.*/APP_VERSION=$(cat ~/.ipmaze)/" /opt/ipmaze-data/.env
    msg_ok "Built IPMaze"

    msg_info "Starting IPMaze"
    systemctl start ipmaze
    msg_ok "Started IPMaze"
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:8000${CL}"
