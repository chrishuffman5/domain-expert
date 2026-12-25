# Python Automation Reference

> System admin (psutil, platform), SSH (paramiko, fabric), email, scheduling, data processing (pandas).

---

## 1. System Administration

```python
import platform, socket, os, getpass

# Platform info
print(platform.system())           # "Linux", "Windows", "Darwin"
print(platform.node())             # hostname
print(platform.release())          # "22.04" / "10"
print(platform.machine())          # "x86_64", "arm64"
print(platform.python_version())

uname = platform.uname()
print(uname.system, uname.node, uname.release)

# Socket
hostname = socket.gethostname()
ip = socket.gethostbyname(hostname)
fqdn = socket.getfqdn()

# psutil (pip install psutil)
import psutil

# CPU
print(f"Cores: {psutil.cpu_count(logical=True)}")
print(f"Usage: {psutil.cpu_percent(interval=1)}%")
per_core = psutil.cpu_percent(percpu=True, interval=1)

# Memory
mem = psutil.virtual_memory()
print(f"RAM: {mem.used/1e9:.1f}/{mem.total/1e9:.1f} GB ({mem.percent}%)")
swap = psutil.swap_memory()

# Disk
for part in psutil.disk_partitions():
    try:
        usage = psutil.disk_usage(part.mountpoint)
        print(f"{part.device} -> {part.mountpoint}: {usage.percent}%")
    except PermissionError:
        pass

io = psutil.disk_io_counters()
print(f"Read: {io.read_bytes/1e6:.1f} MB, Write: {io.write_bytes/1e6:.1f} MB")

# Network
net = psutil.net_io_counters()
print(f"Sent: {net.bytes_sent/1e6:.1f} MB, Recv: {net.bytes_recv/1e6:.1f} MB")
for iface, addrs in psutil.net_if_addrs().items():
    for addr in addrs:
        if addr.family == socket.AF_INET:
            print(f"  {iface}: {addr.address}")

# Processes
for proc in psutil.process_iter(["pid", "name", "cpu_percent", "memory_info"]):
    try:
        info = proc.info
        if info["cpu_percent"] and info["cpu_percent"] > 10:
            print(f"PID {info['pid']} {info['name']}: CPU {info['cpu_percent']}%")
    except (psutil.NoSuchProcess, psutil.AccessDenied):
        pass

# Kill by name
def kill_by_name(name):
    killed = 0
    for proc in psutil.process_iter(["name"]):
        if proc.info["name"] == name:
            proc.kill(); killed += 1
    return killed
```

---

## 2. SSH / Remote

```python
# pip install paramiko
import paramiko
from pathlib import Path

# SSHClient
# Unknown host keys are rejected by default. Never use AutoAddPolicy in automation:
# it accepts any key, so a man-in-the-middle goes unnoticed. Pre-load known_hosts.
def ssh_run(host, user, command, key_path="~/.ssh/id_ed25519"):
    client = paramiko.SSHClient()
    client.load_system_host_keys()
    client.connect(hostname=host, username=user,
                   key_filename=str(Path(key_path).expanduser()), timeout=10)
    stdin, stdout, stderr = client.exec_command(command, timeout=30)
    out = stdout.read().decode()
    err = stderr.read().decode()
    rc  = stdout.channel.recv_exit_status()
    client.close()
    return out, err, rc

out, err, rc = ssh_run("web01.example.com", "ubuntu", "df -h")

# SFTP upload/download
def sftp_upload(host, user, local, remote):
    client = paramiko.SSHClient()
    client.load_system_host_keys()
    client.connect(host, username=user)
    with client.open_sftp() as sftp:
        sftp.put(str(local), remote)
        sftp.chmod(remote, 0o644)
    client.close()

# Paramiko 4.0 removed DSA keys. 5.0 removed SHA-1 key exchange, SHA-1 RSA signatures and
# GSSAPI, so very old SSH servers stop connecting; upgrade the server or pin paramiko<5.
# 5.1 negotiates post-quantum mlkem768x25519-sha256 when `cryptography` offers ML-KEM.

# Fabric (pip install fabric) — higher-level SSH
from fabric import Connection

def deploy(host, user="ubuntu"):
    c = Connection(host=host, user=user)
    result = c.run("sudo systemctl restart nginx", hide=True)
    c.put("./deploy.tar.gz", remote="/tmp/deploy.tar.gz")
    c.close()

# Multiple hosts
from fabric import ThreadingGroup
group = ThreadingGroup(*[f"ubuntu@{h}" for h in ["web01", "web02"]])
group.run("sudo systemctl reload nginx")
```

---

## 3. Email

```python
import os, smtplib, ssl
from email.message import EmailMessage
from pathlib import Path

def send_email(smtp_host, smtp_port, sender, password, recipients,
               subject, body_text, body_html=None, attachments=None):
    msg = EmailMessage()
    msg["Subject"] = subject
    msg["From"] = sender
    msg["To"] = ", ".join(recipients)

    msg.set_content(body_text)
    if body_html:
        msg.add_alternative(body_html, subtype="html")

    for attachment in (attachments or []):
        msg.add_attachment(attachment.read_bytes(), maintype="application",
                           subtype="octet-stream", filename=attachment.name)

    context = ssl.create_default_context()
    with smtplib.SMTP_SSL(smtp_host, smtp_port, context=context) as server:
        server.login(sender, password)
        server.send_message(msg)

# Usage
send_email("smtp.gmail.com", 465, "alerts@example.com", os.environ["SMTP_PASSWORD"],
           ["ops@example.com"], "Disk alert", "Server web01 critical.",
           attachments=[Path("./report.csv")])
```

---

## 4. Scheduling

```python
# pip install schedule
import schedule, time, threading

def backup(): print("Running backup...")
def report(): print("Sending report...")

schedule.every().hour.do(backup)
schedule.every().day.at("08:00").do(report)
schedule.every(5).minutes.do(backup)

# Background thread
def run_scheduler():
    while True:
        schedule.run_pending(); time.sleep(1)
thread = threading.Thread(target=run_scheduler, daemon=True)
thread.start()

# APScheduler 3.x (pip install "apscheduler<4"; 4.x is a redesign with a different API)
from apscheduler.schedulers.background import BackgroundScheduler
from apscheduler.triggers.cron import CronTrigger

scheduler = BackgroundScheduler()
scheduler.add_job(backup, CronTrigger(hour="*/4"))
scheduler.add_job(report, CronTrigger(hour=8, minute=0, day_of_week="mon-fri"))
scheduler.start()

# Cron integration
import subprocess
def install_cron_job(script_path, cron_schedule="0 * * * *"):
    result = subprocess.run(["crontab", "-l"], capture_output=True, text=True)
    existing = result.stdout if result.returncode == 0 else ""
    entry = f"{cron_schedule} /usr/bin/python3 {script_path}\n"
    if entry not in existing:
        subprocess.run(["crontab", "-"], input=existing + entry, text=True, check=True)
```

---

## 5. Data Processing (pandas)

```python
# pip install pandas openpyxl
import pandas as pd
from pathlib import Path

# pandas 3.x: text columns use the `str` dtype instead of `object`, and Copy-on-Write is
# always on. Never write through a chained selection; use .loc on the frame itself:
#   df.loc[df["score"] < 0, "score"] = 0        # works
#   df["score"][df["score"] < 0] = 0            # does nothing to df

# Reading
df = pd.read_csv("data.csv", encoding="utf-8")
df = pd.read_csv("data.csv", dtype={"id": int}, parse_dates=["created_at"], na_values=["", "N/A"])
df = pd.read_excel("data.xlsx", sheet_name="Sheet1")
df = pd.read_json("data.json", orient="records")

# Inspection
print(df.shape, df.dtypes, df.head(), df.describe(), df.isnull().sum())

# Filtering
active = df[df["status"] == "active"]
combo  = df[(df["status"] == "active") & (df["score"] > 80)]

# Transformation
df["score_pct"] = df["score"] / df["score"].max() * 100
df["name_upper"] = df["name"].str.upper()
df = df.dropna(subset=["email"]).fillna({"score": 0}).rename(columns={"id": "user_id"})

# GroupBy
summary = df.groupby("department").agg(
    count=("name", "count"), avg_score=("score", "mean"), max_score=("score", "max"),
).reset_index()

# Merge
merged = pd.merge(df_users, df_orders, on="user_id", how="left")

# Pivot table
pivot = df.pivot_table(values="score", index="department", columns="status", aggfunc="mean")

# Output
df.to_csv("output.csv", index=False, encoding="utf-8")
df.to_json("output.json", orient="records", indent=2)
df.to_excel("output.xlsx", sheet_name="Results", index=False)

# Pipeline pattern
def process_sales(input_path, output_path):
    df = pd.read_csv(input_path, parse_dates=["sale_date"])
    df = df[df["amount"] > 0]
    df["month"] = df["sale_date"].dt.to_period("M")
    monthly = df.groupby(["month", "region"]).agg(
        total=("amount", "sum"), count=("amount", "count")
    ).reset_index()
    monthly.to_csv(output_path, index=False)
    return {"rows": len(df), "revenue": float(df["amount"].sum())}
```
