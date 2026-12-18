#!/usr/bin/env bash

set -e

if [ $UID -eq 0 ]
then
  SUDO=''
else
  SUDO='sudo'
  if ! command -v sudo > /dev/null
  then
    echo "sudo not found but required to bootstrap"
    exit 1
  fi
fi

if [ ! -r /etc/os-release ]
then
  echo "Cannot detect Linux distribution: /etc/os-release is missing or unreadable" >&2
  exit 1
fi

. /etc/os-release
if [ "${ID:-}" != "ubuntu" ]
then
  echo "Only Ubuntu 22.04 or later is supported" >&2
  exit 1
fi

${SUDO} apt-get update
${SUDO} apt-get install -y --no-install-recommends wget apt-transport-https software-properties-common gnupg lsb-release build-essential gfortran curl git sudo cmake cmake-curses-gui python3-dev ccache

wget -O - https://apt.kitware.com/keys/kitware-archive-latest.asc 2>/dev/null | gpg --dearmor - | ${SUDO} tee /usr/share/keyrings/kitware-archive-keyring.gpg >/dev/null
echo "deb [signed-by=/usr/share/keyrings/kitware-archive-keyring.gpg] https://apt.kitware.com/ubuntu/ $(lsb_release -sc) main" | ${SUDO} tee /etc/apt/sources.list.d/kitware.list >/dev/null
${SUDO} apt-get update
${SUDO} apt-get upgrade -y cmake cmake-curses-gui

bash "$(dirname "$0")/bootstrap-uv.sh"
