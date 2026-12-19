# Test in Debian 13

- [Test in Debian 13](#test-in-debian-13)
  - [Summary](#summary)
  - [Install t51 deps](#install-t51-deps)
  - [Setup network without nmcli](#setup-network-without-nmcli)
  - [Setup network using nmcli](#setup-network-using-nmcli)
    - [Just download dependencies/packages](#just-download-dependenciespackages)
    - [Setup keyboard](#setup-keyboard)
  - [Useful commands](#useful-commands)


## Summary

```yml
ISO: https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/debian-13.8.0-amd64-DVD-1.iso
```



## Install t51 deps

```sh
apt install network-manager git netcat-openbsd curl iptables sudo

usermod -aG sudo mario1 # re-start the session to see the change applied

sudo timedatectl set-timezone America/Mexico_City

timedatectl show --property=Timezone --value | sudo tee /etc/timezone


```

<!-- 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

Below commands wew used for setup the VirtualBox Debian machine
-->



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%



## Setup network without nmcli

```sh
# nano /etc/network/interfaces
# auto lo
# iface lo inet loopback
# 
# auto enp0s3
# iface enp0s3 inet static
#     address 192.168.1.8/24
#     gateway 192.168.1.254
#     dns-nameservers 192.168.1.254 1.1.1.1
systemctl restart networking
ip a
```


## Setup network using nmcli

```sh
# 43
# Check interface
nmcli con show

# Cable
sudo nmcli con mod cable ipv4.addresses 192.168.1.8/24
sudo nmcli con mod cable ipv4.gateway 192.168.1.254

# CellPedorro
sudo nmcli con mod cable ipv4.addresses 192.168.43.8/24
sudo nmcli con mod cable ipv4.gateway 192.168.43.1

#common
sudo nmcli con mod cable ipv4.dns "8.8.8.8,8.8.4.4"
sudo nmcli con mod cable ipv4.method manual


# apply changes
sudo nmcli con up cable

curl -sSf -m 3 -I https://www.google.com >/dev/null 2>&1 && echo "There's internet" || echo "NO INTERNET"ṕ
```







```



## Other notes

Wen installing debian (from the ISO) select the following options


```sh
SSH server
Standard system utilities
# AVOID THIS: Debian desktop environment 



```


### Just download dependencies/packages

```sh
sudo apt-get install --download-only -o Dir::State::status=/dev/null network-manager git netcat-openbsd curl iptables sudo
cp /var/cache/apt/archives/*.deb ~/offline_pkgs/
```



### Setup keyboard

```sh
su -
vi /etc/default/keyboard
# XKBMODEL="pc105"
# XKBLAYOUT="latam"
# XKBVARIANT="deadtilde"
# BACKSPACE="guess"
setupcon
```







## Useful commands

```sh
# Turn off the machine
systemctl reboot
systemctl poweroff

## Setup repositories
tee /etc/apt/sources.list.d/debian.sources > /dev/null <<'EOF'
Types: deb
URIs: https://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: https://security.debian.org/debian-security
Suites: trixie-security
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF


# Update system
apt update
```


















