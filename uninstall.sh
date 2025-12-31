#!/bin/bash
################################################################################
# Owjdxb Uninstaller
################################################################################

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

if [ "$EUID" -ne 0 ]; then
    log_error "Please run as root"
    exit 1
fi

TRIM_APPNAME="owjdxb"
BASE_DIR="/opt/apps"
TRIM_PKGHOME="${BASE_DIR}/${TRIM_APPNAME}"

log_warn "Uninstalling ${TRIM_APPNAME}"
echo "Install dir: ${TRIM_PKGHOME}"
echo ""

read -p "Delete application data? (y/n) " -n 1 -r DELETE_DATA
echo

# Stop service
if systemctl is-active --quiet ${TRIM_APPNAME}; then
    log_info "Stopping service..."
    systemctl stop ${TRIM_APPNAME}
fi

# Disable service
if systemctl is-enabled --quiet ${TRIM_APPNAME} 2>/dev/null; then
    log_info "Disabling auto-start..."
    systemctl disable ${TRIM_APPNAME}
fi

# Remove systemd service file
if [ -f "/etc/systemd/system/${TRIM_APPNAME}.service" ]; then
    log_info "Removing service file..."
    rm -f /etc/systemd/system/${TRIM_APPNAME}.service
    systemctl daemon-reload
fi

# Remove temp files
if [ -d "/tmp/.${TRIM_APPNAME}" ]; then
    log_info "Removing temp files..."
    rm -rf /tmp/.${TRIM_APPNAME}
fi

# Remove log
if [ -f "/var/log/apps/${TRIM_APPNAME}.log" ]; then
    log_info "Removing log files..."
    rm -f /var/log/apps/${TRIM_APPNAME}.log
fi

# Remove application directory
if [[ $DELETE_DATA =~ ^[Yy]$ ]]; then
    log_info "Removing application and data..."
    rm -rf "${TRIM_PKGHOME}"
else
    log_info "Removing program files only, keeping data..."
    if [ -d "${TRIM_PKGHOME}/target" ]; then
        rm -rf "${TRIM_PKGHOME}/target"
    fi
    if [ -d "${TRIM_PKGHOME}/etc" ]; then
        rm -rf "${TRIM_PKGHOME}/etc"
    fi
fi

# Remove user
read -p "Delete user ${TRIM_APPNAME}? (y/n) " -n 1 -r DELETE_USER
echo
if [[ $DELETE_USER =~ ^[Yy]$ ]]; then
    if id -u ${TRIM_APPNAME} >/dev/null 2>&1; then
        log_info "Deleting user ${TRIM_APPNAME}..."
        userdel ${TRIM_APPNAME} || true
    fi
fi

log_info "Uninstallation complete!"

if [[ ! $DELETE_DATA =~ ^[Yy]$ ]]; then
    echo ""
    log_warn "Data directory preserved at: ${TRIM_PKGHOME}/var"
    echo "To remove completely: rm -rf ${TRIM_PKGHOME}"
fi

exit 0
