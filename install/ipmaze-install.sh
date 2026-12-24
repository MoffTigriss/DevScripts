#!/usr/bin/env bash

# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/amaze-labs/IPMaze

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt install -y build-essential
msg_ok "Installed Dependencies"

NODE_VERSION="22" setup_nodejs
PYTHON_VERSION="3.13" setup_uv
fetch_and_deploy_gh_release "ipmaze" "amaze-labs/IPMaze" "tarball"

msg_info "Building IPMaze"
cd /opt/ipmaze/frontend
$STD npm ci
$STD npm run build
cd /opt/ipmaze/backend
$STD uv sync --frozen --no-dev --no-install-project
msg_ok "Built IPMaze"

msg_info "Configuring IPMaze"
mkdir -p /opt/ipmaze-data
cat <<ENV >/opt/ipmaze-data/.env
SECRET_KEY=$(openssl rand -hex 32)
DATABASE_FILE=/opt/ipmaze-data/database.db
STATIC_DIR=/opt/ipmaze/frontend/dist
APP_VERSION=$(cat ~/.ipmaze)
COOKIE_SECURE=false
REGISTRATION_ENABLED=true
MALLOC_ARENA_MAX=2
ENV
chmod 600 /opt/ipmaze-data/.env
msg_ok "Configured IPMaze"

msg_info "Creating Service"
cat <<UNIT >/etc/systemd/system/ipmaze.service
[Unit]
Description=IPMaze
After=network.target

[Service]
User=root
WorkingDirectory=/opt/ipmaze/backend
EnvironmentFile=/opt/ipmaze-data/.env
ExecStart=/opt/ipmaze/backend/.venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000 --workers 1 --proxy-headers
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT
systemctl enable -q --now ipmaze
msg_ok "Created Service"

motd_ssh
customize
cleanup_lxc
