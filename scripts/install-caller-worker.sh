#!/bin/bash
set -e

sudo dnf update -y
sudo dnf install -y git python3 python3-pip nodejs npm jq

curl -fsSL https://install.iii.dev/iii/main/install.sh | sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/.local/bin:$PATH"

iii project init quickstart --template quickstart || true
cd ~/quickstart/workers/caller-worker
npm install

sudo cp ~/devops-internship-assignment/systemd/caller-worker.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable caller-worker
