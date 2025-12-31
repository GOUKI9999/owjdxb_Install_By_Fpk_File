#!/bin/bash
################################################################################
# Get Owjdxb Activation URL
################################################################################

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

APP_NAME="owjdxb"
APP_PORT=9118

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Owjdxb Activation URL Retriever${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if service is running
if ! systemctl is-active --quiet ${APP_NAME}; then
    echo -e "${RED}Error: ${APP_NAME} service is not running${NC}"
    echo ""
    echo "Start the service first:"
    echo "  systemctl start ${APP_NAME}"
    echo "  or"
    echo "  /opt/apps/${APP_NAME}/manage.sh start"
    exit 1
fi

echo -e "${GREEN}Service is running${NC}"
echo ""

# Get activation URL
echo "Retrieving activation URL..."
ACTIVATION_URL=$(curl -s -I http://127.0.0.66:${APP_PORT} 2>/dev/null | grep -i "^Location:" | awk '{print $2}' | tr -d '\r\n')

if [ -z "${ACTIVATION_URL}" ]; then
    # Try alternative method
    ACTIVATION_URL=$(curl -s -D - http://127.0.0.66:${APP_PORT} 2>/dev/null | grep -i "^Location:" | awk '{print $2}' | tr -d '\r\n')
fi

if [ -n "${ACTIVATION_URL}" ]; then
    echo ""
    echo -e "${GREEN}Success!${NC}"
    echo ""
    echo "=========================================="
    echo -e "${BLUE}Activation URL:${NC}"
    echo ""
    echo "${ACTIVATION_URL}"
    echo ""
    echo "=========================================="
    echo ""
    echo "Instructions:"
    echo "1. Copy the URL above"
    echo "2. Open it in your browser (Chrome/Firefox/etc.)"
    echo "3. Follow the activation steps on the console"
    echo ""

    # Save to file
    SAVE_FILE="/opt/apps/${APP_NAME}/etc/activation_url.txt"
    echo "${ACTIVATION_URL}" > "${SAVE_FILE}"
    echo -e "URL saved to: ${SAVE_FILE}"
    echo ""

    # Parse URL components
    echo "URL Components:"
    echo "  Console: https://yc.iepose.com/"
    echo "  Hostname: $(echo "${ACTIVATION_URL}" | grep -oP 'hostname=\K[^&]*')"
    echo "  Device ID: $(echo "${ACTIVATION_URL}" | grep -oP 'pid=\K[^&]*')"
    echo ""

    # Copy to clipboard if available
    if command -v xclip >/dev/null 2>&1; then
        echo "${ACTIVATION_URL}" | xclip -selection clipboard
        echo -e "${GREEN}URL copied to clipboard!${NC}"
    elif command -v xsel >/dev/null 2>&1; then
        echo "${ACTIVATION_URL}" | xsel --clipboard
        echo -e "${GREEN}URL copied to clipboard!${NC}"
    else
        echo "Tip: Install xclip or xsel to auto-copy URL to clipboard"
    fi

else
    echo ""
    echo -e "${RED}Failed to retrieve activation URL${NC}"
    echo ""
    echo "Troubleshooting:"
    echo "1. Check if service is responding:"
    echo "   curl -I http://127.0.0.66:${APP_PORT}"
    echo ""
    echo "2. Check service logs:"
    echo "   journalctl -u ${APP_NAME} -n 50"
    echo ""
    echo "3. Check service status:"
    echo "   systemctl status ${APP_NAME}"
    exit 1
fi
