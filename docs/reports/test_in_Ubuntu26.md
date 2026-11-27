# Test in Ubuntu26



Setup network
```sh
test -f /etc/netplan/50-cloud-init.yaml && echo "OK" || echo "File not found"
sudo cp -v /etc/netplan/50-cloud-init.yaml /etc/netplan/50-cloud-init.yaml.backup

MY_NET=43 # Cell Pedorro
MY_NET=1  # Good one
sudo tee /etc/netplan/50-cloud-init.yaml <<EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    enp0s3:
      dhcp4: false
      addresses: [192.168.$MY_NET.8/24]
      routes:
        - to: default
          via: 192.168.$MY_NET.254
      nameservers:
        addresses: [192.168.$MY_NET.254, 1.1.1.1]
EOF

sudo less /etc/netplan/50-cloud-init.yaml

# Cell pedorro

# Checks
sudo netplan try      # reverts automatically if you lose connectivity
ip -br a
ip route
resolvectl status enp0s3


curl -sSf -m 3 -I https://www.google.com >/dev/null 2>&1 && echo "There's internet" || echo "NO INTERNET"
```







Install dependencies 
```sh
sudo apt update
sudo apt install ca-certificates curl network-manager git netcat-openbsd curl iptables

sudo timedatectl set-timezone America/Mexico_City
timedatectl show --property=Timezone --value | sudo tee /etc/timezone

```






Others
```sh
systemctl reboot
systemctl poweroff
```












