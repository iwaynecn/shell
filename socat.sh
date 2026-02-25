#! /bin/bash
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin
export PATH

# ====================================================
#	System Request:CentOS 6+ 、Debian 7+、Ubuntu 14+
#	Author:	Rat's (Modified with Menu Options)
#	Dscription: Socat一键脚本升级版 (带管理菜单)
#	Version: 2.0
# ====================================================

Green="\033[32m"
Font="\033[0m"
Blue="\033[33m"
Red="\033[31m"

rootness(){
    if [[ $EUID -ne 0 ]]; then
       echo -e "${Red}Error: This script must be run as root!${Font}" 1>&2
       exit 1
    fi
}

checkos(){
    if [[ -f /etc/redhat-release ]];then
        OS=CentOS
    elif cat /etc/issue | grep -q -E -i "debian";then
        OS=Debian
    elif cat /etc/issue | grep -q -E -i "ubuntu";then
        OS=Ubuntu
    elif cat /etc/issue | grep -q -E -i "centos|red hat|redhat";then
        OS=CentOS
    elif cat /proc/version | grep -q -E -i "debian";then
        OS=Debian
    elif cat /proc/version | grep -q -E -i "ubuntu";then
        OS=Ubuntu
    elif cat /proc/version | grep -q -E -i "centos|red hat|redhat";then
        OS=CentOS
    else
        echo -e "${Red}Not supported OS, Please reinstall OS and try again.${Font}"
        exit 1
    fi
}

disable_selinux(){
    if [ -s /etc/selinux/config ] && grep 'SELINUX=enforcing' /etc/selinux/config; then
        sed -i 's/SELINUX=enforcing/SELINUX=disabled/g' /etc/selinux/config
        setenforce 0
    fi
}

disable_iptables(){
    systemctl stop firewalld.service >/dev/null 2>&1
    systemctl disable firewalld.service >/dev/null 2>&1
    service iptables stop >/dev/null 2>&1
    chkconfig iptables off >/dev/null 2>&1
}

get_ip(){
    ip=`curl -s http://whatismyip.akamai.com`
}

install_socat(){
    echo -e "${Green}即将安装Socat...${Font}"
    if [ "${OS}" == 'CentOS' ];then
        yum install -y socat
    else
        apt-get -y update
        apt-get install -y socat
    fi
    if command -v socat >/dev/null 2>&1; then
        echo -e "${Green}Socat安装完成！${Font}"
    else
        echo -e "${Red}Socat安装失败，请检查网络或系统包管理器！${Font}"
        exit 1
    fi
}

config_socat(){
    echo -e "${Green}请输入Socat配置信息！${Font}"
    read -p "请输入本地端口:" port1
    read -p "请输入远程端口:" port2
    read -p "请输入远程IP:" socatip
}

start_socat(){
    echo -e "${Green}正在配置Socat...${Font}"
    nohup socat TCP4-LISTEN:${port1},reuseaddr,fork TCP4:${socatip}:${port2} >> /root/socat.log 2>&1 &
    nohup socat -T 600 UDP4-LISTEN:${port1},reuseaddr,fork UDP4:${socatip}:${port2} >> /root/socat.log 2>&1 &
    
    # 写入自启动配置
    if [ "${OS}" == 'CentOS' ];then
        sed -i '/^exit/d' /etc/rc.d/rc.local
        echo "nohup socat TCP4-LISTEN:${port1},reuseaddr,fork TCP4:${socatip}:${port2} >> /root/socat.log 2>&1 &
nohup socat -T 600 UDP4-LISTEN:${port1},reuseaddr,fork UDP4:${socatip}:${port2}  >> /root/socat.log 2>&1 &
" >> /etc/rc.d/rc.local
        chmod +x /etc/rc.d/rc.local
    elif [ -s /etc/rc.local ]; then
        sed -i '/^exit/d' /etc/rc.local
        echo "nohup socat TCP4-LISTEN:${port1},reuseaddr,fork TCP4:${socatip}:${port2} >> /root/socat.log 2>&1 &
nohup socat -T 600 UDP4-LISTEN:${port1},reuseaddr,fork UDP4:${socatip}:${port2}  >> /root/socat.log 2>&1 &
exit 0" >> /etc/rc.local
        chmod +x /etc/rc.local
    else
        echo -e "${Green}检测到系统无rc.local自启，正在为其配置... ${Font}"
        echo "[Unit]
Description=/etc/rc.local
ConditionPathExists=/etc/rc.local
 
[Service]
Type=forking
ExecStart=/etc/rc.local start
TimeoutSec=0
StandardOutput=tty
RemainAfterExit=yes
SysVStartPriority=99
 
[Install]
WantedBy=multi-user.target
" > /etc/systemd/system/rc-local.service

        echo "#!/bin/sh -e
#
# rc.local
#
# This script is executed at the end of each multiuser runlevel.
# Make sure that the script will \"exit 0\" on success or any other
# value on error.
#
# In order to enable or disable this script just change the execution
# bits.
#
# By default this script does nothing.
" > /etc/rc.local
        echo "nohup socat TCP4-LISTEN:${port1},reuseaddr,fork TCP4:${socatip}:${port2} >> /root/socat.log 2>&1 &
nohup socat -T 600 UDP4-LISTEN:${port1},reuseaddr,fork UDP4:${socatip}:${port2}  >> /root/socat.log 2>&1 &
exit 0" >> /etc/rc.local
        chmod +x /etc/rc.local
        systemctl enable rc-local >/dev/null 2>&1
        systemctl start rc-local >/dev/null 2>&1
    fi
    get_ip
    sleep 3
    echo
    echo -e "${Green}Socat代理增加并启动成功!${Font}"
    echo -e "${Blue}你的本地端口为: ${port1}${Font}"
    echo -e "${Blue}你的远程端口为: ${port2}${Font}"
    echo -e "${Blue}你的远程IP为:   ${socatip}${Font}"
    if [ -n "$ip" ]; then
        echo -e "${Blue}你的本地服务器IP为: ${ip}${Font}"
    fi
    echo
    read -p "按任意键返回主菜单..."
    start_menu
}

# 1. 增加代理
add_socat(){
    checkos
    rootness
    disable_selinux
    disable_iptables
    if ! command -v socat >/dev/null 2>&1; then
        install_socat
    else
        echo -e "${Green}检测到Socat已安装，跳过安装步骤！${Font}"
    fi
    config_socat
    start_socat
}

# 2. 查看已有代理
view_socat(){
    clear
    echo -e "${Green}=== 当前运行中的 Socat 代理 ===${Font}"
    echo "------------------------------------------------"
    
    # 获取运行中的TCP进程信息（同时包含UDP同端口）
    lines=()
    while IFS= read -r line; do
        lines+=("$line")
    done < <(ps -ef | grep "socat TCP4-LISTEN" | grep -v grep)
    
    if [ ${#lines[@]} -eq 0 ]; then
        echo -e "${Blue}当前没有运行中的 Socat 代理。${Font}"
    else
        i=1
        for line in "${lines[@]}"; do
            listen_port=$(echo "$line" | awk -F 'TCP4-LISTEN:' '{print $2}' | awk -F ',' '{print $1}')
            target=$(echo "$line" | awk -F 'TCP4:' '{print $2}' | awk '{print $1}')
            echo -e " ${Green}[$i]${Font} 本地监听端口: ${Blue}${listen_port}${Font}  ==>  远程目标: ${Blue}${target}${Font}"
            i=$((i+1))
        done
    fi
    echo "------------------------------------------------"
    read -n 1 -s -r -p "按任意键返回主菜单..."
    start_menu
}

# 3. 删除代理
delete_socat(){
    clear
    echo -e "${Green}=== 请选择要删除的 Socat 代理 ===${Font}"
    echo "------------------------------------------------"
    
    lines=()
    while IFS= read -r line; do
        lines+=("$line")
    done < <(ps -ef | grep "socat TCP4-LISTEN" | grep -v grep)
    
    if [ ${#lines[@]} -eq 0 ]; then
        echo -e "${Blue}当前没有运行中的 Socat 代理，无需删除。${Font}"
        echo "------------------------------------------------"
        read -n 1 -s -r -p "按任意键返回主菜单..."
        start_menu
        return
    fi
    
    i=1
    for line in "${lines[@]}"; do
        listen_port=$(echo "$line" | awk -F 'TCP4-LISTEN:' '{print $2}' | awk -F ',' '{print $1}')
        target=$(echo "$line" | awk -F 'TCP4:' '{print $2}' | awk '{print $1}')
        echo -e " ${Green}[$i]${Font} 本地监听端口: ${Blue}${listen_port}${Font}  ==>  远程目标: ${Blue}${target}${Font}"
        i=$((i+1))
    done
    echo "------------------------------------------------"
    
    read -p "请输入要删除的代理编号 (输入 0 取消并返回): " choice
    if [[ ! "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 0 ] || [ "$choice" -gt "${#lines[@]}" ]; then
        echo -e "${Red}输入有误，请重新输入数字。${Font}"
        sleep 2
        delete_socat
        return
    fi
    
    if [ "$choice" -eq 0 ]; then
        start_menu
        return
    fi
    
    # 提取选中的端口并结束进程
    selected_line="${lines[$((choice-1))]}"
    listen_port=$(echo "$selected_line" | awk -F 'TCP4-LISTEN:' '{print $2}' | awk -F ',' '{print $1}')
    
    # 查找并杀掉该端口的 TCP 和 UDP socat 进程
    pids=$(ps -ef | grep "LISTEN:${listen_port}," | grep -v grep | awk '{print $2}')
    if [ -n "$pids" ]; then
        kill -9 $pids
        echo -e "${Green}已终止本地端口 ${listen_port} 的 Socat 进程。${Font}"
    fi
    
    # 从开机自启动文件中移除相关命令
    if [ -f /etc/rc.d/rc.local ]; then
        sed -i "/LISTEN:${listen_port},/d" /etc/rc.d/rc.local
    fi
    if [ -f /etc/rc.local ]; then
        sed -i "/LISTEN:${listen_port},/d" /etc/rc.local
    fi
    
    echo -e "${Green}代理删除成功！${Font}"
    sleep 2
    start_menu
}

# 主菜单界面
start_menu(){
    clear
    echo -e "=================================="
    echo -e "      ${Green}Socat 一键管理脚本${Font}      "
    echo -e "=================================="
    echo -e " ${Green}1.${Font} 增加代理配置"
    echo -e " ${Green}2.${Font} 查看已有代理"
    echo -e " ${Green}3.${Font} 删除已有代理"
    echo -e " ${Green}0.${Font} 退出脚本"
    echo -e "=================================="
    read -p "请输入数字 [0-3]: " num
    case "$num" in
        1)
            add_socat
            ;;
        2)
            view_socat
            ;;
        3)
            delete_socat
            ;;
        0)
            echo -e "${Green}感谢使用，已退出脚本！${Font}"
            exit 0
            ;;
        *)
            echo -e "${Red}请输入正确的数字 [0-3]${Font}"
            sleep 2
            start_menu
            ;;
    esac
}

# 执行入口
start_menu
