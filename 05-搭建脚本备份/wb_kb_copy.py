import os, sys, paramiko

pwd = os.environ['WBPASS']
local_tgz = os.path.expandvars(r'%USERPROFILE%\kb.tgz')

def conn(host):
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(host, 22, os.environ.get('WBUSER', 'ubuntu'), pwd, timeout=20, allow_agent=False, look_for_keys=False)
    return c

if not os.path.exists(local_tgz):
    c = conn('<MASTER1_IP>')
    sf = c.open_sftp()
    sf.get('/tmp/kb.tgz', local_tgz)
    st = os.stat(local_tgz)
    print('got local', st.st_size, flush=True)
    sf.close(); c.close()
else:
    print('local exists', os.path.getsize(local_tgz), flush=True)

c = conn('<WORKER1_IP>')
sf = c.open_sftp()
sf.put(local_tgz, '/tmp/kb.tgz')
print('uploaded to worker1', flush=True)
sf.close(); c.close()
