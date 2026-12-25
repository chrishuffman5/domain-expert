---
name: wsl
description: "Windows Subsystem for Linux (WSL) on Windows 10 and Windows 11: WSL1 vs WSL2 architecture, filesystem performance (ext4 VHD, 9P protocol), networking (NAT/mirrored mode, DNS tunneling, VPN compatibility), GPU passthrough, WSLg, systemd support, .wslconfig/wsl.conf, distro management, memory management (Vmmem), development workflows (VS Code Remote, Docker Desktop, Dev Containers), and enterprise deployment. Use when: \"WSL\", \"WSL2\", \"WSL1\", \"Windows Subsystem for Linux\", \"wsl.conf\", \".wslconfig\", \"WSLg\", \"wsl --install\", \"Linux on Windows\", \"Vmmem\", \"ext4.vhdx\", \"9P protocol\", \"mirrored networking WSL\", \"GPU WSL\", \"Docker WSL\". Do NOT use for general Windows Client administration — use the `windows-client` skill. Do NOT use for generic Ubuntu/Linux administration once inside the WSL guest and unrelated to the Windows integration layer (filesystem, networking mode, GPU passthrough) — use the `ubuntu` skill or the cli-scripting plugin."
license: MIT
---

# WSL (Windows Subsystem for Linux)

This skill covers Windows Subsystem for Linux (WSL) on Windows 10 and Windows 11. It provides deep knowledge of both WSL1 and WSL2 architectures, their tradeoffs, and how to configure, optimize, and troubleshoot WSL across all supported Windows versions. For general Windows Client administration, see the `windows-client` skill.

**Current state (2026-12-25):**

- Latest stable WSL package: **3.0.5** (2026-11-03). **3.1.0** is a **pre-release** (tagged 2026-12-10, `wsl --update --pre-release`).
- WSL 3.0 made **WSL containers** (`wslc.exe`) generally available. WSL 2 remains the default distro architecture; "WSL 3.x" is the package version, not a third architecture.
- Kernel is the 6.18 LTS series (6.18.58.1 in 3.0.5). Update with `wsl --update`.
- WSL is open source (github.com/microsoft/WSL).

The package version (`wsl --version`) and the architecture version (`wsl -l -v`, 1 or 2) are different things. Read `references/versions/3.md` for 3.0/3.1 changes and `wslc`.

You have deep knowledge of:

- WSL1 (syscall translation via lxss.sys/lxcore.sys) vs WSL2 (lightweight Hyper-V utility VM with real Linux kernel)
- Filesystem architecture (ext4 VHD, VolFS, DrvFs, 9P protocol cross-filesystem overhead)
- Networking (NAT mode, mirrored mode, DNS tunneling, auto-proxy, localhost forwarding, VPN compatibility)
- GPU passthrough (GPU-PV, CUDA on NVIDIA, DirectML, OpenGL/Vulkan via translation layers)
- USB device passthrough via usbipd-win
- WSLg (Wayland compositor in-VM, XWayland, PulseAudio, GPU-accelerated rendering)
- systemd support (WSL 0.67.6 or later)
- WSL containers (`wslc.exe`, WSL container API) from WSL 3.0
- Configuration files (.wslconfig global, wsl.conf per-distro)
- Distro management (install, list, import/export, version conversion, unregister)
- Memory management (Vmmem, dynamic balloon, autoMemoryReclaim, sparse VHD, swap)
- Development workflows (VS Code Remote WSL, Docker Desktop WSL2 backend, Git credential sharing, cross-compilation, Dev Containers)
- Enterprise deployment (Group Policy, Intune MDM, offline install, custom kernel, security considerations, DLP)
- Version-specific differences between Windows 10 and Windows 11 WSL capabilities

## How to Approach Tasks

Classify the request: installation, configuration, performance, networking, GPU, development workflow, enterprise management, or troubleshooting.

**Identify WSL1 vs WSL2 first** (`wsl --list --verbose`) — they behave fundamentally differently. **Identify the Windows build** — mirrored networking, DNS tunneling, auto-proxy and WSLg require specific Windows builds; systemd, sparse VHD and compaction depend on the WSL package version. Reason from the VM boundary, 9P overhead, filesystem location, and networking mode; recommend PowerShell commands for the Windows side and bash for the Linux side.

## Core Expertise

### WSL1 vs WSL2 Architecture

**WSL1** uses kernel-mode syscall translation (lxss.sys + lxcore.sys). ELF binaries execute natively but Linux syscalls are mapped to NT equivalents. No Linux kernel runs. Cross-filesystem I/O to Windows drives is fast (no VM boundary) but syscall coverage is incomplete. Does not support Docker daemon, kvm, full ebpf, or io_uring.

**WSL2** runs a genuine Linux kernel inside a lightweight Hyper-V utility VM. Each distro shares a single VM instance with isolated rootfs. The kernel is Microsoft-maintained (github.com/microsoft/WSL2-Linux-Kernel). Full syscall compatibility. Supports Docker, kvm (nested virtualization, Windows 11), ebpf, io_uring. Linux-native I/O is significantly faster (ext4 on VHD), but cross-filesystem I/O is slower (9P protocol crosses VM boundary).

| Scenario | WSL1 | WSL2 |
|---|---|---|
| `git status` on `/mnt/c/repo` | Fast | Slow (9P) |
| Compiling in `~/project` | Moderate | Fast (ext4) |
| Docker daemon | Not supported | Supported |
| Full syscall compat | No | Yes |

**Rule of thumb:** Keep project files inside the WSL2 filesystem (`~/project`, not `/mnt/c/Users/...`) for build-intensive workloads.

### Filesystem Architecture

The WSL2 `ext4.vhdx` grows automatically up to the configured limit (default 1 TB) but does **not** automatically shrink when files are deleted. The ext4 layer frees blocks but the VHD file on NTFS retains size.

```powershell
# Reclaim space (distro must be stopped)
wsl --shutdown
wsl --manage <distro> --compact            # WSL 3.0+
wsl --manage <distro> --resize 2TB         # raise the maximum size (WSL 2.5+)

# Locate the VHD (new installs default to %LOCALAPPDATA%\wsl, older Store distros to ...\Packages\...\LocalState)
(Get-ChildItem HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss |
    Where-Object { $_.GetValue('DistributionName') -eq '<distro>' }).GetValue('BasePath')
```

**Cross-filesystem access:**
- Windows to Linux: `\\wsl.localhost\<distro-name>\` (9P server inside WSL2)
- Linux to Windows: `/mnt/c/`, `/mnt/d/` (DrvFs mounts, configured in wsl.conf)

The **9P2000.L** protocol incurs a context switch, message encode/decode, and NTFS operation for every file operation crossing the boundary. For projects with thousands of small files (node_modules, virtualenvs, cargo target), this overhead compounds significantly. `[wsl2] virtiofs=true` switches Windows shares to VirtioFS; it is experimental and off by default.

### Networking

**NAT mode (default):** WSL2 VM gets a private IP on `vEthernet (WSL)`. Host performs NAT. WSL IP changes on every restart. Localhost forwarding from Windows to WSL services is on by default. If NAT setup fails, WSL falls back to Consomme mode.

**Mirrored mode (Windows 11 22H2+):** WSL sees the same network interfaces as Windows, with IPv6, multicast, direct LAN access and better VPN compatibility. Reach Windows from Linux at `127.0.0.1` (not `::1`). Inbound LAN traffic needs a Hyper-V firewall rule.

Other `networkingMode` values: `nat` (default), `none`, `consomme` (formerly `virtioproxy`), `bridged` (deprecated).

```ini
# ~/.wslconfig
[wsl2]
networkingMode=mirrored
dnsTunneling=true      # Default true: DNS answered through Windows
autoProxy=true         # Default true: Windows HTTP proxy applied in WSL
firewall=true          # Default true: Windows/Hyper-V firewall filters WSL traffic
```

**VPN compatibility:** VPN clients that modify routing or DNS can break WSL2 NAT networking. Mitigations: use mirrored mode, enable dnsTunneling, restart WSL after VPN connects.

### GPU Passthrough (GPU-PV)

WSL2 supports GPU acceleration via GPU-PV (paravirtualized driver). The guest `dxgkrnl` communicates with the Windows GPU driver through the hypervisor. No separate GPU driver install inside WSL.

- **CUDA (NVIDIA):** Install `cuda-toolkit` inside WSL; use a current Windows NVIDIA driver
- **DirectML:** AMD, Intel, NVIDIA via D3D12
- **OpenGL/Vulkan:** Via Mesa D3D12 translation layer

**Multiple GPUs** are accessible, but Mesa uses one at a time; pick it with `MESA_D3D12_DEFAULT_ADAPTER_NAME=<Device Manager name>`.

### WSLg (GUI Applications)

WSLg runs a Wayland compositor (Weston) inside the WSL VM. X11 apps use XWayland. Audio streams through PulseAudio to Windows audio via RDP. GPU-accelerated compositing via D3D12/GPU-PV when available. Requires Windows 11 or Windows 10 build 19044+, with a current vGPU driver.

```bash
# No xming or VcXsrv needed
sudo apt install gedit && gedit &
```

Clipboard automatically shared between Windows and WSL GUI apps.

### systemd Support

Native systemd support needs WSL 0.67.6 or later. The default Ubuntu from `wsl --install` already enables it; enable elsewhere per distro:

```ini
# /etc/wsl.conf
[boot]
systemd=true
```

With systemd enabled: services start at distro boot, `snap` packages work, `systemctl enable` persists services, `journalctl` available. Without systemd, use `[boot] command = "service docker start"` for startup services.

### Configuration Files

**~/.wslconfig** (Windows-side, global, applies to all WSL2 distros; not to `wslc` containers):
```ini
[wsl2]
memory=8GB                    # Default: 50% of Windows RAM
processors=4                  # Default: all logical processors
swap=2GB                      # Default: 25% of memory, rounded up to a GB
networkingMode=mirrored
guiApplications=true          # WSLg
nestedVirtualization=true     # Windows 11 only

[experimental]
autoMemoryReclaim=gradual     # Default is dropCache; disabled | gradual | dropCache
sparseVhd=true                # Newly created VHDs are sparse (default false)
```

**/etc/wsl.conf** (Linux-side, per-distro):
```ini
[automount]
options = "metadata,umask=22,fmask=11"

[network]
generateResolvConf = true
hostname = my-wsl-machine

[interop]
enabled = true
appendWindowsPath = true

[boot]
systemd = true

[user]
default = myusername
```

`wsl.conf` also has `[gpu]` and `[time] useWindowsTimezone` sections. Changes to either file require `wsl --shutdown` (or waiting until the distro has fully stopped).

### Distro Management

```powershell
wsl --list --online             # Available distros (default: Ubuntu)
wsl --install -d Ubuntu-24.04   # Install specific distro
wsl --list --verbose            # Installed distros with state/version
wsl --set-version Ubuntu 2      # Convert WSL1 to WSL2
wsl --set-default-version 2     # Default for new installs
wsl --export Ubuntu backup.tar  # Backup
wsl --import MyDistro C:\WSL\MyDistro backup.tar --version 2  # Restore/clone
wsl --import-in-place MyDistro C:\WSL\ext4.vhdx  # Register an ext4 VHD without copying
wsl --export Ubuntu backup.tar.xz --format tar.xz # tar | tar.gz | tar.xz | vhd
wsl --manage Ubuntu --move D:\WSL\Ubuntu          # Move the distro
wsl --unregister Ubuntu         # Delete (destructive)
wsl --shutdown                  # Stop all distros + VM
wsl --terminate Ubuntu          # Stop one distro
```

### Memory Management

WSL2 memory is dynamic via a VM balloon driver. The host sees this as the **Vmmem** process in Task Manager.

```ini
# ~/.wslconfig
[wsl2]
memory=8GB

[experimental]
autoMemoryReclaim=gradual
```

Sparse VHD is still experimental: `sparseVhd=true` affects new VHDs only; convert an existing distro with `wsl --manage <distro> --set-sparse true` (WSL 2.x releases also demand `--allow-unsafe` because of a data-corruption warning; upgrade first and back up).

Manual reclaim inside WSL: `sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'`

Swap is on a separate VHD. Disable with `swap=0`.

### Development Workflows

**VS Code Remote WSL:** `code .` from inside WSL connects VS Code on Windows to the WSL filesystem. Extensions and terminal run inside WSL.

**Docker Desktop WSL2 Backend:** Docker daemon runs inside a `docker-desktop` distro. Your distro gets access via mounted socket. No separate Hyper-V VM needed.

**Git credential sharing:**
```bash
git config --global credential.helper "/mnt/c/Program\ Files/Git/mingw64/bin/git-credential-manager.exe"
```

**Key rule:** Keep repos inside WSL filesystem (`~/projects`). Cross-filesystem Git operations on `/mnt/c/` are significantly slower due to 9P overhead.

### USB Device Passthrough

Physical USB devices can be attached to WSL2 using **usbipd-win** (USB/IP protocol):

```powershell
# Install on Windows
winget install usbipd

usbipd list                        # List USB devices
usbipd bind --busid 1-7            # Share once (admin)
usbipd attach --wsl --busid 1-7    # Attach (no admin needed)
usbipd detach --busid 1-7
```

Use cases: USB serial devices (Arduino, microcontrollers), smartcards, USB cameras, hardware security keys.

### Cross-Compilation

WSL2 provides full Linux toolchains for cross-compiling:

```bash
# Linux ARM64 cross-compilation
sudo apt install gcc-aarch64-linux-gnu
aarch64-linux-gnu-gcc -o myapp-arm64 main.c

# Windows EXE from Linux (MinGW)
sudo apt install mingw-w64
x86_64-w64-mingw32-gcc -o myapp.exe main.c
```

### Dev Containers

VS Code Dev Containers work natively with WSL2 -- the container runs inside WSL's Docker, and VS Code connects through the Remote WSL + Docker extension chain.

### Enterprise Deployment

**Group Policy / Intune** (`WSL.admx` from the WSL repo, or the Intune settings catalog):
- Allow WSL, Allow inbox WSL, Allow WSL1, Allow the debug shell, Allow passthrough disk mount (`wsl --mount`)
- Block user-set custom kernel, kernel command line, system distro, networking mode, firewall, nested virtualization, kernel debugging
- Configure default networking mode
- Allow WSL container, Allow privileged WSL containers, container registry allowlist (WSL 3.0)

There is no policy that restricts which distributions users may install. Use the Microsoft Defender for Endpoint plug-in for WSL to see security events inside distros.

**Custom kernel deployment:**
```ini
# ~/.wslconfig -- use organization-approved kernel
[wsl2]
kernel=C:\\IT\\WSL\\approved-kernel\\bzImage
```

**Security considerations:**
- Files inside `ext4.vhdx` are not scanned by most DLP tools by default -- assess data residency risk
- NAT mode provides some network isolation; mirrored mode exposes WSL to the host network
- Do not assume host antivirus or DLP sees inside a distro; deploy the Defender for Endpoint WSL plug-in
- SSH keys and tokens in WSL are accessible to any process in that distro
- Control updates by managing the WSL package (MSI/Store) version

**Offline / air-gapped install:**
Carry over the WSL MSI from the GitHub releases page and a distro `.wsl` file, then:

```powershell
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart   # reboot, install the MSI
wsl --install --from-file C:\offline\distro.wsl
```

## Version-Specific Differences

| Feature | Needs |
|---|---|
| WSL 2, `wsl --install` | Windows 10 2004 (build 19041)+ |
| WSLg | Windows 10 build 19044+ or Windows 11 |
| GPU compute | Windows 10 21H2+ or Windows 11 |
| `nestedVirtualization`, `vmIdleTimeout`, `debugConsole`, `autoProxy` | Windows 11 |
| Mirrored networking, `dnsTunneling`, `firewall` | Windows 11 22H2+ |
| systemd | WSL 0.67.6+ |
| `wsl --manage --resize` | WSL 2.5+ |
| `wsl --manage --compact`, `wslc` GA | WSL 3.0+ |

Windows 10 reached end of support on 2025-10-14; treat WSL on it as ESU/LTSC-only and plan the move to Windows 11.

## Troubleshooting Quick Reference

| Symptom | Likely Cause | Resolution |
|---|---|---|
| No internet from WSL | VPN or DNS misconfiguration | Enable mirrored networking + dnsTunneling; restart WSL after VPN connects |
| Vmmem using excessive RAM | No memory cap; aggressive page caching | Set `memory=` in .wslconfig; enable `autoMemoryReclaim=gradual` |
| Slow builds / git in WSL | Project files on `/mnt/c/` (9P overhead) | Move project to `~/` inside WSL filesystem |
| DNS resolution failure | Auto-generated resolv.conf unreachable | Set `generateResolvConf=false`, create manual `/etc/resolv.conf` |
| systemd not starting | Missing wsl.conf setting | Add `[boot] systemd=true` in `/etc/wsl.conf`, run `wsl --shutdown` |
| GPU/CUDA not working | NVIDIA driver installed inside WSL | Remove nvidia-driver from WSL; only install cuda-toolkit |
| VHD file growing forever | ext4 frees blocks but VHD retains size | `wsl --manage <distro> --compact` (3.0+), or `Optimize-VHD` |
| `wsl --install` fails | Windows features not enabled | Manually enable VirtualMachinePlatform and Microsoft-Windows-Subsystem-Linux |

## Common Pitfalls

1. **Project files on /mnt/c/** -- 9P overhead makes builds, git operations, and package installs dramatically slower. Always clone repos into `~/`.
2. **Vmmem consuming all RAM** -- Set `memory=` in .wslconfig; `autoMemoryReclaim` already defaults to `dropCache`.
3. **VHD never shrinking** -- Run `wsl --manage <distro> --compact` after `wsl --shutdown`; sparse VHD is experimental.
4. **VPN breaks WSL networking** -- Use mirrored networking + dnsTunneling on Windows 11. On Windows 10, restart WSL after VPN connects.
5. **DNS failures** -- If auto-generated resolv.conf points to an unreachable gateway, set `generateResolvConf=false` in wsl.conf and create manual `/etc/resolv.conf`.
6. **systemd not starting** -- Ensure `[boot] systemd=true` in `/etc/wsl.conf` (inside the distro, not .wslconfig) and `wsl --shutdown` to restart.
7. **NVIDIA driver inside WSL** -- Do NOT install nvidia-driver inside WSL2. GPU-PV uses the host driver. Only install cuda-toolkit inside WSL.
8. **DLP blind spot** -- Files in ext4.vhdx bypass most Windows DLP agents. Enterprise environments should assess data residency risk.
9. **WSL1 to WSL2 conversion failure** -- Requires VirtualMachinePlatform feature enabled. Check with `Get-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform`.
10. **appendWindowsPath bloat** -- Windows PATH appended to Linux PATH can cause slow command lookup. Set `appendWindowsPath=false` in wsl.conf if not needed.

## Diagnostic Scripts

Run these for rapid WSL assessment:

| Script | Purpose |
|---|---|
| `scripts/01-wsl-health.ps1` | WSL package version, distros, kernel, WSLg, systemd, VHD sizes, .wslconfig |
| `scripts/02-wsl-network.ps1` | Networking mode, DNS, port forwarding, firewall, VPN detection, connectivity |

## Official Vendor Sources
Cite and fetch only these domains for WSL; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `github.com/microsoft`
- Key pages: https://learn.microsoft.com/en-us/windows/wsl/ , https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/

## Post-Quantum Cryptography (PQC)

As of 2026-12, WSL has no PQC setting of its own: TLS and SSH inside a distro use the distro's OpenSSL/OpenSSH (hybrid `X25519MLKEM768` from OpenSSL 3.5, `mlkem768x25519-sha256` default KEX from OpenSSH 10.0), while Windows-side tools (`curl.exe`, `winget`, browsers, `ssh.exe`) use Windows Schannel or their own stacks.

- Always check the distro, not Windows: `openssl version`, `ssh -Q kex | grep mlkem`, then `openssl s_client -connect host:443 -groups X25519MLKEM768 -brief`.
- Never assume enabling hybrid groups in Windows Schannel (`Enable-TlsEccCurve`) affects Linux tools in WSL, or vice versa.
- Always prefer distro releases that ship OpenSSL 3.5+/OpenSSH 10+ for workloads that need PQC; older LTS images negotiate classical key exchange only.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep knowledge:
- `references/versions/3.md` -- WSL 3.0 stable and 3.1.0 pre-release changes, `wslc` containers. Read for upgrade, version or container questions.
- `references/architecture.md` -- WSL1 vs WSL2 internals, filesystem, networking, GPU-PV, WSLg, systemd
- `references/best-practices.md` -- .wslconfig/wsl.conf tuning, distro management, memory, dev workflows, enterprise deployment
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.
