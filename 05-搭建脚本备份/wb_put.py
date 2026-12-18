import os, sys, time, paramiko

host = sys.argv[1]
local = sys.argv[2]
remote = sys.argv[3]
user = os.environ.get('WBUSER', 'ubuntu')  # 改成你的登录用户名，或用 WBUSER 环境变量指定
pwd = os.environ.get('WBPASS')
assert pwd, 'WBPASS missing'

client = paramiko.SSHClient()
client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
client.connect(host, 22, user, pwd, timeout=15, allow_agent=False, look_for_keys=False)
sftp = client.open_sftp()
try:
    sftp.mkdir(os.path.dirname(remote))
except Exception:
    pass
total = os.path.getsize(local)
t0 = time.time()
last = t0

def cb(sent, tot):
    global last
    now = time.time()
    if now - last >= 2 or sent == tot:
        speed = sent / max(now - t0, 0.001) / 1024 / 1024
        print(f'  {sent/1024/1024:.1f}/{tot/1024/1024:.1f} MB  {speed:.1f} MB/s', flush=True)
        last = now

sftp.put(local, remote, callback=cb)
st = sftp.stat(remote)
print(f'DONE {remote} size={st.st_size} expected={total} match={st.st_size == total}')
sftp.close()
client.close()
