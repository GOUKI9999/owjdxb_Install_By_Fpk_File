# Owjdxb FPK Installer for Generic Linux

Install Owjdxb (节点小宝) from FPK package on any standard Linux system.

## Quick Start

```bash
# 1. Upload files to your Linux server
#    - owjdxb_fnos_x64_4.0.3-447.fpk (your fpk file)
#    - install_from_fpk.sh (this installer)

# 2. Fix line endings (IMPORTANT!)
#    Scripts created on Windows need conversion:
sed -i 's/\r$//' install_from_fpk.sh
#    Or use: dos2unix install_from_fpk.sh

# 3. Run installation
chmod +x install_from_fpk.sh
sudo ./install_from_fpk.sh owjdxb_fnos_x64_4.0.3-447.fpk

# 4. Access web interface
http://YOUR_SERVER_IP:9118
```

> **Note**: If you get "cannot execute: required file not found" error, it means the script has Windows line endings. See `FIX_LINE_ENDINGS.txt` for solutions.

## What This Script Does

### Installation Steps

1. **Extract FPK** - Automatically detects and extracts the FPK package
2. **Verify Contents** - Checks for required files (manifest, app.tgz)
3. **Create Directories** - Sets up standard directory structure at `/opt/apps/owjdxb/`
4. **Extract Application** - Unpacks app.tgz to target directory
5. **Copy Scripts** - Installs management scripts and configs
6. **Set Permissions** - Configures file permissions and creates app user
7. **Configure Device** - Reads machine-id as device serial number
8. **Create Service** - Generates systemd service file
9. **Create Management Script** - Provides convenient manage.sh utility
10. **Complete** - Saves installation info and optionally starts service

### Directory Structure

After installation:

```
/opt/apps/owjdxb/
├── target/              # Application files
│   ├── bin/owjdxb      # Main binary
│   ├── start.sh        # Start script
│   ├── stop.sh         # Stop script
│   └── ...
├── var/                 # Data directory
│   └── store/          # Application data
├── etc/                 # Config files
└── manage.sh           # Management script

/etc/systemd/system/
└── owjdxb.service      # Systemd service

/tmp/.owjdxb/
└── owjdxb.pid          # PID file
```

## Management Commands

### Using manage.sh (Recommended)

```bash
/opt/apps/owjdxb/manage.sh start      # Start service
/opt/apps/owjdxb/manage.sh stop       # Stop service
/opt/apps/owjdxb/manage.sh restart    # Restart service
/opt/apps/owjdxb/manage.sh status     # Check status
/opt/apps/owjdxb/manage.sh logs       # View logs (live)
/opt/apps/owjdxb/manage.sh enable     # Enable auto-start
/opt/apps/owjdxb/manage.sh disable    # Disable auto-start
/opt/apps/owjdxb/manage.sh info       # Show installation info
```

### Using systemctl

```bash
sudo systemctl start owjdxb
sudo systemctl stop owjdxb
sudo systemctl restart owjdxb
sudo systemctl status owjdxb
sudo systemctl enable owjdxb
sudo journalctl -u owjdxb -f
```

## Access Application

### Get Activation URL

The service requires device activation through the web console. After installation, get the activation URL:

```bash
# Method 1: Using the dedicated tool
chmod +x get_activation_url.sh
./get_activation_url.sh

# Method 2: Using show_access_info.sh
./show_access_info.sh

# Method 3: Manual curl
curl -I http://localhost:9118 | grep Location
```

This will give you a URL like:
```
https://yc.iepose.com/jdxb_server_pc_v3/?client=onewu&hostname=...&pid=...
```

**Copy this URL and open it in your browser (Windows/Mac) to activate the device.**

### Find Your Server IP

```bash
hostname -I
# or
ip addr show
```

### Important Note

The service listens on `127.0.0.66:9118` (localhost only) by default. This means:
- ✓ You can access the **activation console** URL from anywhere (it redirects to iepose.com)
- ✗ You **cannot** access `http://SERVER_IP:9118` directly from outside

To enable external access to the local service, see [Public Access Guide](PUBLIC_ACCESS_GUIDE.md)

## Configuration

### Default Settings

- **Install directory**: `/opt/apps/owjdxb`
- **Data directory**: `/opt/apps/owjdxb/var/store`
- **Service port**: `9118`
- **Run as**: `root` (can be changed)

### Change Port

Edit start script:
```bash
sudo vim /opt/apps/owjdxb/target/start.sh
```

Find and modify:
```bash
${binpath} -d -s --port=9118 $@
```

Change to your desired port, then restart:
```bash
/opt/apps/owjdxb/manage.sh restart
```

### Run as Non-Root User

1. Edit service file:
```bash
sudo vim /etc/systemd/system/owjdxb.service
```

2. Change User:
```ini
User=owjdxb
```

3. Update permissions:
```bash
sudo chown -R owjdxb:owjdxb /opt/apps/owjdxb
```

4. Reload and restart:
```bash
sudo systemctl daemon-reload
sudo systemctl restart owjdxb
```

## Uninstallation

### Using Uninstall Script

```bash
chmod +x uninstall.sh
sudo ./uninstall.sh
```

The script will ask:
- Delete application data? (y/n)
- Delete user? (y/n)

### Manual Uninstall

```bash
# Stop and disable service
sudo systemctl stop owjdxb
sudo systemctl disable owjdxb
sudo rm /etc/systemd/system/owjdxb.service
sudo systemctl daemon-reload

# Remove application
sudo rm -rf /opt/apps/owjdxb

# Remove temp files
sudo rm -rf /tmp/.owjdxb

# Remove user (optional)
sudo userdel owjdxb
```

## Troubleshooting

### Service Won't Start

**Check logs:**
```bash
sudo journalctl -u owjdxb -n 50
```

**Check port availability:**
```bash
sudo netstat -tlnp | grep 9118
# or
sudo ss -tlnp | grep 9118
```

**Check file permissions:**
```bash
ls -l /opt/apps/owjdxb/target/bin/owjdxb
```

**Check dependencies:**
```bash
ldd /opt/apps/owjdxb/target/bin/owjdxb
```

### Can't Access Web Interface

**Check if service is running:**
```bash
sudo systemctl status owjdxb
```

**Check firewall:**
```bash
# Ubuntu/Debian
sudo ufw allow 9118

# CentOS/RHEL
sudo firewall-cmd --permanent --add-port=9118/tcp
sudo firewall-cmd --reload
```

**Check listening address:**
```bash
sudo netstat -tlnp | grep owjdxb
```

### Installation Failed

**Check FPK file integrity:**
```bash
md5sum owjdxb_fnos_x64_4.0.3-447.fpk
file owjdxb_fnos_x64_4.0.3-447.fpk
```

**Check available disk space:**
```bash
df -h
```

**Check system architecture:**
```bash
uname -m  # Should be x86_64
```

## Requirements

- **OS**: Any modern Linux with systemd
- **Architecture**: x86_64
- **Permissions**: root access required
- **Dependencies**: tar, systemd (usually pre-installed)
- **Disk space**: ~15MB for application

## Supported Systems

Tested on:
- Ubuntu 18.04+
- Debian 9+
- CentOS 7+
- RHEL 7+
- Other systemd-based distributions

## FAQ

**Q: What is FPK format?**
A: FPK is the package format used by Fnnas (飞牛NAS) system. It's essentially a tar.gz archive containing application files and metadata.

**Q: Can I install on non-Fnnas systems?**
A: Yes! This script allows you to install FPK packages on any standard Linux system.

**Q: How much disk space is needed?**
A: About 10-15MB for the application, plus data storage depends on usage.

**Q: Can I change the installation directory?**
A: Yes, edit the `BASE_DIR` variable in install_from_fpk.sh before running.

**Q: How do I backup my data?**
A: Backup the `/opt/apps/owjdxb/var/store/` directory.

**Q: Will uninstalling delete my data?**
A: The uninstall script will ask if you want to keep or delete data.

**Q: Can I run multiple instances?**
A: Not with this script. You'd need to modify ports and directory names.

**Q: How do I upgrade to a new version?**
A: Stop the service, backup data, uninstall old version, install new version, restore data.

## Support

- Official website: https://www.iepose.com/
- Application version: 4.0.3
- Architecture: x86_64

## License

This installer script is for educational and research purposes.
The application itself is property of the original author.

---

## Summary - Quick Reference

```bash
# Install
sudo ./install_from_fpk.sh owjdxb_fnos_x64_4.0.3-447.fpk

# Start
/opt/apps/owjdxb/manage.sh start

# Access
http://SERVER_IP:9118

# Logs
/opt/apps/owjdxb/manage.sh logs

# Uninstall
sudo ./uninstall.sh
```
