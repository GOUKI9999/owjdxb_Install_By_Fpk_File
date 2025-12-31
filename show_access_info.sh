#!/bin/bash
################################################################################
# Show Access Information for Owjdxb
################################################################################

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

APP_NAME="owjdxb"
APP_PORT=9118
INSTALL_DIR="/opt/apps/${APP_NAME}"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Owjdxb Access Information${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if service is running
if systemctl is-active --quiet ${APP_NAME}; then
    echo -e "${GREEN}Service Status: RUNNING${NC}"
else
    echo -e "${YELLOW}Service Status: STOPPED${NC}"
    echo "Start with: ${INSTALL_DIR}/manage.sh start"
    echo ""
    exit 0
fi

echo ""
echo "Available Access URLs:"
echo ""

# Local access
echo "1. Local Access (on server):"
echo "   http://localhost:${APP_PORT}"
echo "   http://127.0.0.1:${APP_PORT}"
echo ""

# Internal network IPs
ALL_IPS=$(hostname -I)
if [ -n "${ALL_IPS}" ]; then
    echo "2. Internal Network Access:"
    for ip in ${ALL_IPS}; do
        echo "   http://${ip}:${APP_PORT}"
    done
    echo ""
fi

# Public IP
echo "3. Public IP Access:"
PUBLIC_IP=$(curl -s --connect-timeout 3 ifconfig.me 2>/dev/null || curl -s --connect-timeout 3 icanhazip.com 2>/dev/null || curl -s --connect-timeout 3 ipinfo.io/ip 2>/dev/null || echo "")

if [ -n "${PUBLIC_IP}" ]; then
    echo "   Public IP: ${PUBLIC_IP}"
    echo "   URL: http://${PUBLIC_IP}:${APP_PORT}"
    echo ""

    # Check if port is listening
    if netstat -tln 2>/dev/null | grep -q ":${APP_PORT} " || ss -tln 2>/dev/null | grep -q ":${APP_PORT} "; then
        LISTEN_ADDR=$(netstat -tln 2>/dev/null | grep ":${APP_PORT} " | awk '{print $4}' | head -1 || ss -tln 2>/dev/null | grep ":${APP_PORT} " | awk '{print $4}' | head -1)
        echo "   Service is listening on: ${LISTEN_ADDR}"

        if echo "${LISTEN_ADDR}" | grep -q "127.0.0.1"; then
            echo -e "   ${YELLOW}WARNING: Service is only listening on localhost!${NC}"
            echo "   External access is NOT possible with current configuration."
            echo ""
            echo "   To allow external access, you may need to configure the"
            echo "   service to listen on 0.0.0.0 instead of 127.0.0.1"
        elif echo "${LISTEN_ADDR}" | grep -q "0.0.0.0"; then
            echo -e "   ${GREEN}Good: Service is listening on all interfaces${NC}"
            echo ""
            echo "   For public access, ensure:"
            echo "   - Firewall allows port ${APP_PORT}"
            echo "   - Cloud security group allows port ${APP_PORT}"
            echo "   - Router port forwarding (if behind NAT)"
        fi
    fi
else
    echo "   Could not detect public IP"
    echo "   (No internet connection or behind firewall)"
fi

echo ""
echo "========================================"
echo ""

# Check firewall status
echo "Firewall Status:"
if command -v ufw >/dev/null 2>&1; then
    if ufw status | grep -q "Status: active"; then
        if ufw status | grep -q "${APP_PORT}"; then
            echo -e "   ${GREEN}UFW: Port ${APP_PORT} is allowed${NC}"
        else
            echo -e "   ${YELLOW}UFW: Port ${APP_PORT} is NOT allowed${NC}"
            echo "   Allow with: sudo ufw allow ${APP_PORT}"
        fi
    else
        echo "   UFW: inactive"
    fi
elif command -v firewall-cmd >/dev/null 2>&1; then
    if firewall-cmd --state 2>/dev/null | grep -q "running"; then
        if firewall-cmd --list-ports 2>/dev/null | grep -q "${APP_PORT}"; then
            echo -e "   ${GREEN}firewalld: Port ${APP_PORT} is open${NC}"
        else
            echo -e "   ${YELLOW}firewalld: Port ${APP_PORT} is NOT open${NC}"
            echo "   Open with: sudo firewall-cmd --permanent --add-port=${APP_PORT}/tcp"
            echo "               sudo firewall-cmd --reload"
        fi
    else
        echo "   firewalld: not running"
    fi
else
    echo "   No common firewall detected (ufw/firewalld)"
fi

echo ""
echo "========================================"
echo ""

# Get activation URL
echo "Device Activation:"
echo ""

ACTIVATION_URL=$(curl -s -I http://127.0.0.66:${APP_PORT} 2>/dev/null | grep -i "^Location:" | awk '{print $2}' | tr -d '\r\n')

if [ -n "${ACTIVATION_URL}" ]; then
    echo -e "${GREEN}Activation URL:${NC}"
    echo "${ACTIVATION_URL}"
    echo ""
    echo "Copy this URL and open in your browser to activate/manage the device."
    echo ""

    # Check if saved activation URL exists
    if [ -f "/opt/apps/${APP_NAME}/etc/activation_url.txt" ]; then
        SAVED_URL=$(cat "/opt/apps/${APP_NAME}/etc/activation_url.txt")
        if [ "${SAVED_URL}" != "${ACTIVATION_URL}" ]; then
            echo "Note: URL has changed since installation."
            echo "${ACTIVATION_URL}" > "/opt/apps/${APP_NAME}/etc/activation_url.txt"
        fi
    fi
else
    echo "Could not retrieve activation URL."
    echo "Try: curl -I http://localhost:${APP_PORT} | grep Location"
fi

echo ""
echo "========================================"
echo ""

# Show how to test access
echo "Test Access:"
echo "  From server:  curl http://localhost:${APP_PORT}"
if [ -n "${PUBLIC_IP}" ]; then
    echo "  From outside: curl http://${PUBLIC_IP}:${APP_PORT}"
fi

echo ""
