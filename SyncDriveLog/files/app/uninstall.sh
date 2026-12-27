#!/bin/sh
################################################################################
# SyncDriveLog uninstall hook (called by Custom Apps Loader app_delete.sh)
################################################################################

PATH=/fs/rwdata/dev:/bin:/usr/bin:/sbin:/usr/sbin:$PATH
MODNAME="SYNCDRIVELOG"
DATA_DIR="/fs/images/fmods_mods_data/syncdrivelog"
IPC_DIR="/fs/tmpfs/syncdrivelog"
STARTUP="/fs/mp/scripts/startup_gf.sh"
INSTALLED_MODS="/fs/mp/etc/installed_mods.txt"

_pids=$(pidin ar 2>/dev/null | awk '/syncdrivelogd\.sh/ && !/awk/ {print $1}')
if [ -n "${_pids}" ]; then
    kill -9 ${_pids} 2>/dev/null || true
fi
slay -f syncdrivelogd.sh 2>/dev/null || true
rm -rf -- "${IPC_DIR}" 2>/dev/null || true

if [ -f "${STARTUP}" ]; then
    sed -i '/syncdrivelogd\.sh/d' "${STARTUP}" 2>/dev/null || true
fi

if [ -f "${INSTALLED_MODS}" ]; then
    sed -i "/^${MODNAME}$/d" "${INSTALLED_MODS}" 2>/dev/null || true
fi

rm -f -- "${DATA_DIR}/syncdrivelogd.sh" 2>/dev/null || true
rm -rf -- "${DATA_DIR}/langs" "${DATA_DIR}/docs" 2>/dev/null || true
