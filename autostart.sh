cat << 'EOF' > /etc/init.d/auto_fan
#!/bin/sh /etc/rc.common

START=99
STOP=10

USE_PROCD=1

start_service() {
    procd_open_instance
    procd_set_param command /usr/bin/auto_fan.sh
    procd_set_param respawn # 挂掉自动重启
    procd_close_instance
}
EOF

# 赋予执行权限并启用开机自启
chmod +x /etc/init.d/auto_fan
/etc/init.d/auto_fan enable
/etc/init.d/auto_fan start

# chech state
/etc/init.d/auto_fan status
