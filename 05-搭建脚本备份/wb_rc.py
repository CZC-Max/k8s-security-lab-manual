import os, sys, base64, paramiko

host = sys.argv[1]
cmd_b64 = sys.argv[2]
user = os.environ.get('WBUSER', 'ubuntu')  # 改成你的登录用户名，或用 WBUSER 环境变量指定
pwd = os.environ.get('WBPASS')
assert pwd, 'WBPASS missing'

client = paramiko.SSHClient()
client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
client.connect(host, 22, user, pwd, timeout=15, allow_agent=False, look_for_keys=False)

cmd = 'echo ' + pwd + ' | sudo -S bash -c "echo ' + cmd_b64 + ' | base64 -d | bash"'
stdin, stdout, stderr = client.exec_command(cmd, get_pty=True)
for line in stdout:
    sys.stdout.write(line)
    sys.stdout.flush()
sys.stdout.write('RC=' + str(stdout.channel.recv_exit_status()) + '\n')
client.close()
