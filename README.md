# ROOT-IP-CHANGER
A Termux based system-wide Tor IP rotator for rooted Android phones, built for cyber security learning, privacy research, authorised penetration testing and network analysis. This tool routes all traffic of your phone through Tor, automatically requests a new Tor identity every few seconds and shows every new IP address in your terminal in real time.
![Have a look👀](.//Screenshot_2026-05-24-13-26-02-261_com.termux-edit.jpg) 

## 📌 About The Tool

**STRANGER Rooted IP Rotator** (`rooted-ip.sh`) is a bash script for Termux that needs a rooted phone. Unlike the normal version, you do not have to set any Wi-Fi proxy. Using root and `iptables`, the script forces the traffic of the whole phone (Wi-Fi and mobile data) through Tor, so apps that ignore proxy settings cannot leak your real IP.

## 🎯 What Is It Used For?

- Routing the complete phone traffic through Tor without any manual proxy setup
- Learning how transparent Tor proxying, `iptables` and Tor circuits work
- Hiding your real public IP from the websites and apps you use during research and practice labs
- Testing how a website or service behaves when requests come from changing IP addresses (on systems you own or have permission to test)
- Practicing in cyber security labs and CTF style environments

## ⚙️ How It Works

1. **Root check** - The script checks for root access and asks Termux for root permission. If root is missing, it stops and tells you to use the non-root version (`ip.sh`).
2. **Auto setup** - On the first run it checks and installs everything it needs (`tor`, `curl`, `proxychains-ng`, `procps`). No manual package installation is required.
3. **Tor starts** - It creates a private Tor config with a SOCKS5 port (`9050`), a transparent proxy port (`9040`), a DNS port (`5353`) and a control port protected by a random password generated on every run. It then waits until Tor is fully connected (Bootstrapped 100%).
4. **System-wide routing** - Using root, it adds `iptables` rules that redirect all TCP traffic and DNS requests of the phone to Tor. All Tor itself traffic is excluded so it can connect to the network.
5. **Kill switch and leak protection** - Everything that is not going through Tor (other UDP traffic, ping, IPv6) is blocked. If Tor stops, your internet stops instead of leaking your real IP.
6. **IP rotation loop** - Every few seconds (6 seconds by default) it sends a `NEWNYM` signal to Tor to request a new identity. It then checks your current IP the same way normal phone traffic goes out and prints it in red.
7. **Clean exit** - Press `Ctrl+C` and the script removes all firewall rules, stops Tor, releases the wake lock and restores your normal internet.

## ✨ Features

- System-wide Tor routing for Wi-Fi and mobile data
- No Wi-Fi proxy setup needed
- Automatic installation of required packages and dependencies
- New IP shown in red colour in the terminal
- Custom rotation interval (default 6 seconds)
- Kill switch: no internet if Tor stops, so no IP leak
- IPv6 leak protection
- Works with `proxychains4` for Termux command line tools
- Keeps Termux awake while running (wake lock)
- Firewall rules are removed automatically on exit

## 📋 Requirements

- Rooted Android phone (Magisk or KernelSU)
- Termux (from F-Droid) with root permission allowed
- Kernel with `iptables` support for `owner` and `REDIRECT`
- Internet connection for the first run

## 📥 Installation

```
pkg update && pkg upgrade
```

```
pkg install git
```

```
git clone https://github.com/kittensecteam/YOUR-REPO-NAME.git
```

```
cd YOUR-REPO-NAME
```

```
bash rooted-ip.sh
```

To use a custom interval (for example 10 seconds):

```
bash rooted-ip.sh 10
```

> Allow the root popup when it appears. The first run takes a little longer because it installs the required packages and Tor needs 30 to 90 seconds to connect.

## 🛠️ Important Notes

- Set Android **Private DNS to Off** in your phone settings, otherwise DNS may fail
- Commands run inside Termux bypass Tor because Tor shares the same user ID. Run your tools with `proxychains4`, for example:

```
proxychains4 nmap -sT -Pn target.com
```

- Android may show a "No internet" warning because its connection check goes through Tor. This is normal
- Local network traffic (`192.168.x.x` and `172.16.x.x`) is not sent through Tor

## 🚑 Emergency Restore

If the script crashes and your internet does not work, run this in Termux:

```
su -c "sh ~/.tor-rotator/rules.sh stop 0"
```

Or simply restart your phone. All rules are removed on reboot.

## ⚠️ Limitations

- Only TCP and DNS work through Tor. UDP apps like voice calls, some games and QUIC do not work, and ping is blocked
- Tor limits identity changes to about once every 10 seconds, so a faster interval will not always give a different IP
- Existing connections keep their old IP, only new connections use the new identity
- Some websites block Tor exit IPs and the connection speed is slower than normal
- If your kernel does not support the required `iptables` features, the script will stop with an error
- This tool does **not** make you 100% anonymous. Logins, cookies, browser fingerprint and your device identity can still reveal you

## 🛑 Disclaimer

This tool is made for **educational purposes and authorised testing only**. Only test systems that you own or have written permission to test. The developer is not responsible for any misuse or damage caused by this tool.

<div align="center">

![Have a look👀](.//Screenshot_2026-05-24-13-26-02-261_com.termux-edit.jpg) 

### 🛡️ Cybersecurity Researcher • Ethical Hacker • Security Explorer • Open Source Developer

<br>

<a href="https://github.com/kittensecteam">
<img src="https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white"/>
</a>

<a href="https://www.instagram.com/ceo.kittensec">
<img src="https://img.shields.io/badge/Instagram-E4405F?style=for-the-badge&logo=instagram&logoColor=white"/>
</a>

<a href="https://x.com/thebaidar">
<img src="https://img.shields.io/badge/X-000000?style=for-the-badge&logo=x&logoColor=white"/>
</a>

<a href="https://www.facebook.com/share/1JbumLyrUs/">
<img src="https://img.shields.io/badge/Facebook-1877F2?style=for-the-badge&logo=facebook&logoColor=white"/>
</a>

<a href="https://whatsapp.com/channel/0029VbBHZK35fM5TATDGil3o">
<img src="https://img.shields.io/badge/WhatsApp-25D366?style=for-the-badge&logo=whatsapp&logoColor=white"/>
</a>

<br><br>

<img src="https://readme-typing-svg.demolab.com?font=JetBrains+Mono&weight=600&size=24&duration=3500&pause=1200&color=808080&center=true&vCenter=true&width=900&lines=Cybersecurity+Researcher;Ethical+Hacker;Penetration+Tester;Python+Developer;Open+Source+Developer;Bug+Bounty+Learner;OSINT+Researcher;Always+Learning+New+Things..." alt="Typing SVG"/>

</div>
