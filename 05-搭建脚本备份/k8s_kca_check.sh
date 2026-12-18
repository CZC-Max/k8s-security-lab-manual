# 已脱敏：先替换 <MASTER1_IP>~<WORKER1_IP> 占位符
for ip in "<MASTER1_IP>" "<MASTER2_IP>" "<MASTER3_IP>" "<WORKER1_IP>"; do
  echo "== $ip:10250 =="
  echo | timeout 6 openssl s_client -connect $ip:10250 -CAfile /etc/kubernetes/pki/ca.crt 2>/dev/null | grep -E "Verify return code|subject=|issuer=" | head -3
done
