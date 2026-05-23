#!/bin/bash
set -e

sudo dnf update -y
sudo dnf install -y git python3 python3-pip nodejs npm jq socat

curl -fsSL https://install.iii.dev/iii/main/install.sh | sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/.local/bin:$PATH"

iii project init quickstart --template quickstart || true
cd ~/quickstart
iii worker add iii-http || true

sudo cp ~/devops-internship-assignment/systemd/iii-engine.service /etc/systemd/system/
sudo cp ~/devops-internship-assignment/systemd/api-proxy.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable iii-engine api-proxy
