# WSL Best Practices Reference

## .wslconfig Configuration (Global)

Located at `C:\Users\<username>\.wslconfig`. Applies to all WSL2 distros. Requires `wsl --shutdown` to take effect after changes.

### Resource Limits

```ini
[wsl2]
memory=8GB          # Hard cap for VM (default: 50% of host RAM)
processors=4        # vCPU limit (default: all logical processors)
swap=2GB            # Swap size (default: 25% of memory, rounded up to a GB)
swapFile=C:\\temp\\wsl-swap.vhdx   # Custom swap location
```

Size `memory=` based on workload. For development (Node.js, Python, Go): 4-8 GB is typical. For ML/AI workloads: 16+ GB. For Docker-heavy workflows: account for container overhead.

### Networking

```ini
[wsl2]
networkingMode=mirrored    # Default is nat; mirrored needs Win11 22H2+
dnsTunneling=true          # Default true
autoProxy=true             # Default true
firewall=true              # Default true
```

Use mirrored mode in enterprise environments where VPN and DNS split-horizon are common. NAT mode is acceptable for simple home/lab setups.

### Memory Reclaim

```ini
[experimental]
autoMemoryReclaim=gradual   # disabled | gradual | dropCache (default)
sparseVhd=true              # Experimental: newly created VHDs are sparse
```

`dropCache` releases cache immediately; choose `gradual` when builds suffer from a cold cache.

### Features

```ini
[wsl2]
guiApplications=true        # WSLg (default: true)
nestedVirtualization=true   # Windows 11; default true
defaultVhdSize=50GB         # Maximum VHD size for new distros (default 1TB)
```

## wsl.conf Configuration (Per-Distro)

Located at `/etc/wsl.conf` inside each distro. Takes effect on next distro start.

### Recommended Configuration

```ini
[automount]
enabled = true
root = /mnt/
options = "metadata,umask=22,fmask=11"
mountFsTab = true

[network]
generateHosts = true
generateResolvConf = true    # Set false only for custom DNS
hostname = dev-wsl

[interop]
enabled = true               # Launch Windows executables from Linux
appendWindowsPath = true     # Add Windows PATH to Linux PATH

[boot]
systemd = true               # Enable systemd (recommended)

[user]
default = myusername
```

### When to Disable resolv.conf Generation

Set `generateResolvConf = false` when:
- Corporate DNS requires specific server addresses not provided by the WSL NAT gateway
- Using custom DNS-over-HTTPS resolvers
- WSL DNS consistently fails despite Windows DNS working

After disabling, create `/etc/resolv.conf` manually:
```
nameserver 1.1.1.1
nameserver 8.8.8.8
```

## Distro Management

### Import/Export Strategy

Regularly export critical distros as backups:
```powershell
wsl --export Ubuntu-24.04 C:\backups\ubuntu-24-04.tar
```

Use import to create clean development environments:
```powershell
wsl --import DevEnv C:\WSL\DevEnv C:\backups\ubuntu-base.tar --version 2
```

Use `--import-in-place` for VHD-based workflows:
```powershell
wsl --import-in-place MyDistro C:\WSL\MyDistro\ext4.vhdx
```

### Version Management

Always use WSL2 for new distros:
```powershell
wsl --set-default-version 2
```

Convert legacy WSL1 distros:
```powershell
wsl --set-version <Distro> 2
```

WSL1 is only preferable when cross-filesystem I/O to `/mnt/c/` performance is critical and the workload does not need Docker, full syscall compatibility, or GPU access.

## Memory Management

### Preventing Vmmem Bloat

1. Set a memory cap in `.wslconfig`:
   ```ini
   [wsl2]
   memory=8GB
   ```

2. Tune automatic memory reclaim (on by default as `dropCache`):
   ```ini
   [experimental]
   autoMemoryReclaim=gradual
   ```

3. Manual reclaim when needed:
   ```bash
   sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
   ```

4. Full shutdown releases all memory:
   ```powershell
   wsl --shutdown
   ```

### VHD Size Management

Compact after large deletions (WSL 3.0+):
```powershell
wsl --shutdown
wsl --manage <distro> --compact
```

Older WSL: `Optimize-VHD -Path <BasePath>\ext4.vhdx -Mode Full` (Hyper-V module). Sparse VHD (`--set-sparse true`) is experimental; back up first.

## Development Workflows

### Project File Location

**Critical rule:** Keep all actively developed project files inside the WSL2 filesystem (`~/projects/`), not on `/mnt/c/`. The 9P protocol overhead for cross-filesystem access makes builds, git operations, and package installs dramatically slower.

```bash
# Good: project inside WSL filesystem
cd ~/projects && git clone https://github.com/user/repo

# Bad: project on Windows drive accessed from WSL
cd /mnt/c/Users/me/repos/repo    # Slow for builds and git
```

### VS Code Integration

Use VS Code Remote WSL extension:
```bash
cd ~/projects/myapp
code .    # Opens VS Code connected to WSL filesystem
```

Extensions and terminal run inside WSL. File operations are fast because VS Code's server runs inside WSL2 directly on ext4.

### Docker Best Practices

**Docker Desktop WSL2 backend** (recommended for most users):
- Docker daemon runs in a dedicated `docker-desktop` distro
- Your distro gets Docker CLI access via mounted socket
- Enable WSL integration in Docker Desktop settings per distro

**Docker Engine directly in WSL** (no Docker Desktop):
```bash
# Requires systemd=true in /etc/wsl.conf
sudo apt install docker.io
sudo systemctl enable docker
sudo systemctl start docker
sudo usermod -aG docker $USER
```

### Git Configuration

```bash
# Credential sharing with Windows Git Credential Manager
git config --global credential.helper "/mnt/c/Program\ Files/Git/mingw64/bin/git-credential-manager.exe"

# Line ending handling
git config core.autocrlf input

# If forced to use /mnt/c/ paths
git config core.filemode false
```

### Cross-Compilation

WSL2 provides full Linux toolchains:
```bash
sudo apt install gcc-aarch64-linux-gnu    # Linux ARM64
sudo apt install mingw-w64                # Windows EXE from Linux
```

## Enterprise Deployment

### Group Policy / Intune Controls

WSL is managed with `WSL.admx` or the Intune settings catalog. Recommended hardening: disable inbox WSL, WSL1, the debug shell, and user-set custom kernel, kernel command line, system distro, networking mode, firewall, nested virtualization and kernel debugging. On WSL 3.0+ decide on **Allow WSL container**, **Allow privileged WSL containers** and the registry allowlist.

No policy restricts which distributions users may install.

### Custom Kernel Deployment

For environments requiring approved kernel builds:
```ini
[wsl2]
kernel=C:\\IT\\WSL\\approved-kernel\\bzImage
```

### Security Considerations

1. **DLP blind spot:** Files inside `ext4.vhdx` are not scanned by most Windows DLP tools. Assess data residency risk for sensitive environments.

2. **Network isolation:** NAT mode provides some isolation. Mirrored mode exposes WSL to the same network as the host. Choose based on security posture.

3. **Monitoring:** use the Microsoft Defender for Endpoint plug-in for WSL; do not assume host tools see inside a distro.

4. **Credential exposure:** SSH keys, tokens, and secrets stored in WSL are accessible to any process running in that distro. Use ssh-agent with timeout and consider hardware-backed key storage.

### Offline / Air-Gapped Install

```powershell
# Bring the WSL MSI (GitHub releases) and a distro .wsl file to the machine
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
# reboot, install the MSI, then:
wsl --install --from-file C:\offline\distro.wsl
```

### WSL Kernel Updates in Managed Environments

The kernel ships with the WSL package. In managed environments, control updates by:
1. Using a custom kernel path in `.wslconfig`
2. Managing WSL Store app updates via Intune Store app policies
3. Using `wsl --update` in controlled maintenance windows

## Common Commands Reference

```powershell
# Management
wsl --install                         # Install WSL + default distro
wsl --install -d <Distro>             # Install specific distro
wsl --update                          # Update WSL package
wsl --version                         # Version info
wsl --status                          # Default distro, version, kernel
wsl --list --verbose                  # All distros with state/version
wsl --shutdown                        # Stop all distros + VM
wsl --terminate <Distro>              # Stop one distro
wsl --set-default-version 2           # New distros default to WSL2
wsl --set-version <Distro> 2          # Convert to WSL2
wsl --export <Distro> <file.tar>      # Backup
wsl --import <Name> <dir> <file.tar>  # Restore/clone
wsl --unregister <Distro>             # Delete (destructive!)
wsl --mount <disk>                    # Mount physical disk in WSL2
wsl --manage <Distro> --compact       # Compact VHD (3.0+)
wsl --manage <Distro> --resize 2TB    # Change max VHD size (2.5+)
wsl --update --pre-release            # Opt into pre-releases (3.1.0 today)
```

```bash
# Diagnostics inside WSL
uname -r                              # Kernel version
cat /etc/wsl.conf                     # Per-distro config
cat /proc/version                     # Full kernel string
systemctl status                      # systemd health
df -h /                               # Disk usage
free -h                               # Memory usage
ip addr show eth0                     # WSL IP
cat /etc/resolv.conf                  # DNS config
```
