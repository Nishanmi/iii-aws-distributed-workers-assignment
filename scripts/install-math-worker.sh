#!/bin/bash
set -e

sudo dnf update -y
sudo dnf install -y git python3 python3-pip python3.11 python3.11-pip nodejs npm jq

curl -fsSL https://install.iii.dev/iii/main/install.sh | sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/.local/bin:$PATH"

iii project init quickstart --template quickstart || true
cd ~/quickstart
python3.11 -m pip install --upgrade pip
python3.11 -m pip install iii-sdk==0.11.0 watchfiles

sudo cp ~/devops-internship-assignment/systemd/math-worker.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable math-worker
