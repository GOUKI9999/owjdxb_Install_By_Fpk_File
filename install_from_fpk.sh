#!/bin/bash
################################################################################
# Owjdxb FPK Installer for Generic Linux
#
# Usage:
#   sudo ./install_from_fpk.sh /path/to/owjdxb.fpk
#
################################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

log_step() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

################################################################################
# Check arguments
################################################################################

if [ "$EUID" -ne 0 ]; then
    log_error "Please run as root"
    echo "Usage: sudo $0 /path/to/owjdxb.fpk"
    exit 1
fi

if [ -z "$1" ]; then
    log_error "Please specify fpk file path"
    echo "Usage: sudo $0 /path/to/owjdxb.fpk"
    exit 1
fi

FPK_FILE="$1"

if [ ! -f "${FPK_FILE}" ]; then
    log_error "FPK file not found: ${FPK_FILE}"
    exit 1
fi

FPK_FILE=$(realpath "${FPK_FILE}")

log_info "FPK file: ${FPK_FILE}"
log_info "File size: $(du -h "${FPK_FILE}" | cut -f1)"

################################################################################
# Extract FPK
################################################################################

log_step "Step 1: Extract FPK file"

TEMP_EXTRACT_DIR="/tmp/fpk_extract_$$"
mkdir -p "${TEMP_EXTRACT_DIR}"

log_info "Temp directory: ${TEMP_EXTRACT_DIR}"

cd "${TEMP_EXTRACT_DIR}"

log_info "Detecting file type..."
FILE_TYPE=$(file -b "${FPK_FILE}")
log_info "File type: ${FILE_TYPE}"

if file "${FPK_FILE}" | grep -q "gzip compressed"; then
    log_info "Extracting as gzip..."
    tar -xzf "${FPK_FILE}"
elif file "${FPK_FILE}" | grep -q "POSIX tar archive"; then
    log_info "Extracting as tar..."
    tar -xf "${FPK_FILE}"
elif file "${FPK_FILE}" | grep -q "Zip archive"; then
    log_info "Extracting as zip..."
    unzip -q "${FPK_FILE}"
else
    log_warn "Unknown format, trying tar..."
    tar -xf "${FPK_FILE}" 2>/dev/null || tar -xzf "${FPK_FILE}" 2>/dev/null || {
        log_error "Failed to extract fpk file"
        exit 1
    }
fi

log_info "FPK extracted successfully"

################################################################################
# Verify FPK contents
################################################################################

log_step "Step 2: Verify FPK contents"

if [ ! -f "${TEMP_EXTRACT_DIR}/manifest" ]; then
    log_error "manifest not found"
    exit 1
fi

if [ ! -f "${TEMP_EXTRACT_DIR}/app.tgz" ]; then
    log_error "app.tgz not found"
    exit 1
fi

log_info "FPK verification passed"

# Read manifest
if grep -q "appname" "${TEMP_EXTRACT_DIR}/manifest"; then
    APP_NAME=$(grep "^appname" "${TEMP_EXTRACT_DIR}/manifest" | awk -F'=' '{print $2}' | tr -d ' ')
    APP_VERSION=$(grep "^version" "${TEMP_EXTRACT_DIR}/manifest" | awk -F'=' '{print $2}' | tr -d ' ')
    log_info "App name: ${APP_NAME}"
    log_info "App version: ${APP_VERSION}"
else
    APP_NAME="owjdxb"
    log_warn "Cannot read app name from manifest, using default: ${APP_NAME}"
fi

################################################################################
# Configure installation
################################################################################

log_step "Step 3: Configure installation"

BASE_DIR="/opt/apps"

TRIM_APPNAME="${APP_NAME}"
TRIM_APPDEST="${BASE_DIR}/${TRIM_APPNAME}/target"
TRIM_PKGVAR="${BASE_DIR}/${TRIM_APPNAME}/var"
TRIM_PKGHOME="${BASE_DIR}/${TRIM_APPNAME}"
INST_ETC="${BASE_DIR}/${TRIM_APPNAME}/etc"
INST_LOG="/var/log/apps/${TRIM_APPNAME}.log"

APP_PORT=9118
STORE_DIR="${TRIM_PKGVAR}/store"

log_info "Install dir: ${TRIM_PKGHOME}"
log_info "Program dir: ${TRIM_APPDEST}"
log_info "Data dir: ${TRIM_PKGVAR}"

echo ""
read -p "Continue installation? (y/n) " -n 1 -r CONFIRM_INSTALL
echo
if [[ ! $CONFIRM_INSTALL =~ ^[Yy]$ ]]; then
    log_info "Installation cancelled"
    rm -rf "${TEMP_EXTRACT_DIR}"
    exit 0
fi

################################################################################
# Create directories
################################################################################

log_step "Step 4: Create directories"

mkdir -p "${TRIM_APPDEST}"
mkdir -p "${TRIM_PKGVAR}"
mkdir -p "${STORE_DIR}"
mkdir -p "${INST_ETC}"
mkdir -p "$(dirname ${INST_LOG})"

log_info "Directories created"

################################################################################
# Extract app files
################################################################################

log_step "Step 5: Extract application"

log_info "Extracting app.tgz to ${TRIM_APPDEST}..."
tar -xzf "${TEMP_EXTRACT_DIR}/app.tgz" -C "${TRIM_APPDEST}"

log_info "App extracted successfully"

################################################################################
# Copy scripts and configs
################################################################################

log_step "Step 6: Copy scripts and configs"

if [ -d "${TEMP_EXTRACT_DIR}/cmd" ]; then
    log_info "Copying cmd scripts..."
    cp -r "${TEMP_EXTRACT_DIR}/cmd" "${TRIM_APPDEST}/"
    chmod +x "${TRIM_APPDEST}/cmd/"*
fi

if [ -d "${TEMP_EXTRACT_DIR}/config" ]; then
    log_info "Copying config files..."
    cp -r "${TEMP_EXTRACT_DIR}/config/"* "${INST_ETC}/" 2>/dev/null || true
fi

if [ -f "${TEMP_EXTRACT_DIR}/manifest" ]; then
    log_info "Copying manifest..."
    cp "${TEMP_EXTRACT_DIR}/manifest" "${INST_ETC}/"
fi

################################################################################
# Set permissions
################################################################################

log_step "Step 7: Set permissions"

log_info "Setting permissions..."

chmod +x "${TRIM_APPDEST}/bin/${TRIM_APPNAME}" 2>/dev/null || chmod +x "${TRIM_APPDEST}/bin/"* 2>/dev/null || true
chmod +x "${TRIM_APPDEST}/"*.sh 2>/dev/null || true

if ! id -u "${TRIM_APPNAME}" >/dev/null 2>&1; then
    log_info "Creating user ${TRIM_APPNAME}..."
    useradd -r -s /bin/false "${TRIM_APPNAME}" 2>/dev/null || true
fi

################################################################################
# Get device SN
################################################################################

log_step "Step 8: Configure device"

if [ -f "/etc/machine-id" ]; then
    DEVICE_SN=$(cat /etc/machine-id)
elif [ -f "/var/lib/dbus/machine-id" ]; then
    DEVICE_SN=$(cat /var/lib/dbus/machine-id)
else
    DEVICE_SN=$(hostname)-$(date +%s)
fi

log_info "Device SN: ${DEVICE_SN}"

################################################################################
# Create systemd service
################################################################################

log_step "Step 9: Create systemd service"

cat > /etc/systemd/system/${TRIM_APPNAME}.service << EOF
[Unit]
Description=${TRIM_APPNAME} Remote Assistant
After=network.target

[Service]
Type=forking
User=root
WorkingDirectory=${TRIM_APPDEST}
ExecStart=${TRIM_APPDEST}/start.sh --sn=${DEVICE_SN} --store=${STORE_DIR}
ExecStop=${TRIM_APPDEST}/stop.sh
PIDFile=/tmp/.${TRIM_APPNAME}/${TRIM_APPNAME}.pid
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
log_info "Systemd service created"

################################################################################
# Create management script
################################################################################

log_step "Step 10: Create management script"

cat > "${TRIM_PKGHOME}/manage.sh" << 'MANAGE_EOF'
#!/bin/bash
SERVICE_NAME="${TRIM_APPNAME}"

case "$1" in
    start)
        systemctl start ${SERVICE_NAME}
        echo "Service started"
        ;;
    stop)
        systemctl stop ${SERVICE_NAME}
        echo "Service stopped"
        ;;
    restart)
        systemctl restart ${SERVICE_NAME}
        echo "Service restarted"
        ;;
    status)
        systemctl status ${SERVICE_NAME}
        ;;
    enable)
        systemctl enable ${SERVICE_NAME}
        echo "Auto-start enabled"
        ;;
    disable)
        systemctl disable ${SERVICE_NAME}
        echo "Auto-start disabled"
        ;;
    logs)
        journalctl -u ${SERVICE_NAME} -f
        ;;
    info)
        cat /opt/apps/owjdxb/etc/installer-variables
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|status|enable|disable|logs|info}"
        exit 1
        ;;
esac
MANAGE_EOF

# Replace ${TRIM_APPNAME} in manage.sh
sed -i "s/\${TRIM_APPNAME}/${TRIM_APPNAME}/g" "${TRIM_PKGHOME}/manage.sh"
chmod +x "${TRIM_PKGHOME}/manage.sh"

log_info "Management script created: ${TRIM_PKGHOME}/manage.sh"

################################################################################
# Save installation info
################################################################################

log_step "Step 11: Save installation info"

cat > "${INST_ETC}/installer-variables" << EOF
TRIM_APPNAME=${TRIM_APPNAME}
TRIM_APPDEST=${TRIM_APPDEST}
TRIM_PKGVAR=${TRIM_PKGVAR}
TRIM_PKGHOME=${TRIM_PKGHOME}
DEVICE_SN=${DEVICE_SN}
STORE_DIR=${STORE_DIR}
APP_PORT=${APP_PORT}
APP_VERSION=${APP_VERSION}
INSTALL_DATE=$(date)
FPK_FILE=${FPK_FILE}
EOF

log_info "Installation info saved to: ${INST_ETC}/installer-variables"

################################################################################
# Cleanup temp files
################################################################################

log_info "Cleaning up temp files..."
rm -rf "${TEMP_EXTRACT_DIR}"

################################################################################
# Installation complete
################################################################################

log_step "Installation Complete!"

# Get all IP addresses
ALL_IPS=$(hostname -I)
LOCAL_IP=$(echo ${ALL_IPS} | awk '{print $1}')

# Try to get public IP
PUBLIC_IP=$(curl -s --connect-timeout 3 ifconfig.me 2>/dev/null || curl -s --connect-timeout 3 icanhazip.com 2>/dev/null || curl -s --connect-timeout 3 ipinfo.io/ip 2>/dev/null || echo "")

cat << EOF

================================================================
  Application: ${TRIM_APPNAME}
  Version: ${APP_VERSION}
  Install dir: ${TRIM_PKGHOME}
  Data dir: ${STORE_DIR}
  Service port: ${APP_PORT}
  Device SN: ${DEVICE_SN}
================================================================

Management commands:
  ${TRIM_PKGHOME}/manage.sh start      # Start service
  ${TRIM_PKGHOME}/manage.sh stop       # Stop service
  ${TRIM_PKGHOME}/manage.sh restart    # Restart service
  ${TRIM_PKGHOME}/manage.sh status     # Check status
  ${TRIM_PKGHOME}/manage.sh logs       # View logs
  ${TRIM_PKGHOME}/manage.sh enable     # Auto-start
  ${TRIM_PKGHOME}/manage.sh info       # Show info

Or use systemctl:
  systemctl start ${TRIM_APPNAME}
  systemctl status ${TRIM_APPNAME}

Web access URLs:
EOF

# Display all available IPs
echo "  Local access:"
echo "    http://localhost:${APP_PORT}"
echo "    http://127.0.0.1:${APP_PORT}"

if [ -n "${ALL_IPS}" ]; then
    echo ""
    echo "  Internal network access:"
    for ip in ${ALL_IPS}; do
        echo "    http://${ip}:${APP_PORT}"
    done
fi

if [ -n "${PUBLIC_IP}" ]; then
    echo ""
    echo "  Public IP (if port ${APP_PORT} is open):"
    echo "    http://${PUBLIC_IP}:${APP_PORT}"
    echo ""
    echo "  Note: You may need to:"
    echo "    - Configure firewall to allow port ${APP_PORT}"
    echo "    - Set up port forwarding on your router"
    echo "    - Check cloud provider security groups"
fi

echo ""
echo "================================================================"
echo ""

echo ""
read -p "Start service now? (y/n) " -n 1 -r START_NOW
echo
if [[ $START_NOW =~ ^[Yy]$ ]]; then
    log_info "Starting service..."
    systemctl start ${TRIM_APPNAME}
    sleep 3
    systemctl status ${TRIM_APPNAME} --no-pager
    echo ""

    # Get activation URL
    log_info "Retrieving activation URL..."
    sleep 2
    ACTIVATION_URL=$(curl -s -I http://127.0.0.66:${APP_PORT} 2>/dev/null | grep -i "^Location:" | awk '{print $2}' | tr -d '\r\n')

    if [ -n "${ACTIVATION_URL}" ]; then
        echo ""
        echo "=========================================="
        echo -e "${GREEN}Device Activation URL:${NC}"
        echo ""
        echo "${ACTIVATION_URL}"
        echo ""
        echo "Copy this URL and open in your browser to activate the device."
        echo "=========================================="
        echo ""

        # Save to file
        echo "${ACTIVATION_URL}" > "${INST_ETC}/activation_url.txt"
        log_info "Activation URL saved to: ${INST_ETC}/activation_url.txt"
    else
        log_warn "Could not retrieve activation URL automatically"
        echo "You can get it later by running: curl -I http://localhost:${APP_PORT} | grep Location"
    fi
fi

echo ""
read -p "Enable auto-start? (y/n) " -n 1 -r ENABLE_AUTOSTART
echo
if [[ $ENABLE_AUTOSTART =~ ^[Yy]$ ]]; then
    systemctl enable ${TRIM_APPNAME}
    log_info "Auto-start enabled"
fi

exit 0
