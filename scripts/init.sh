#!/usr/bin/env bash
# Provisioning script: installs Python and common libraries on Amazon Linux 2023.
set -euo pipefail

echo "[init] updating system packages"
sudo dnf -y update

echo "[init] installing Python 3 and build tools"
sudo dnf -y install python3 python3-pip python3-virtualenv git gcc make

echo "[init] upgrading pip"
sudo python3 -m pip install --upgrade pip

echo "[init] installing common Python libraries"
sudo python3 -m pip install \
  requests \
  boto3 \
  numpy \
  pandas \
  pyyaml

echo "[init] done. python3=$(python3 --version), pip3=$(pip3 --version)"
