Banana Pi R3太吵了 同时引脚定义是反的 如果懒得安装kmod-hwmon-pwmfan
提供一个轻量脚本，用于通过 Sysfs 控制接在 Banana Pi R3（或类似 MediaTek 设备）上的 PWM 风扇转速。

**适配反相 PWM 风扇**：针对逻辑低电平有效的风扇做了占空比反相映射，实现真正的极致静音。

---

## 🚀 快速使用

### 1. 安装脚本

在 OpenWrt 终端运行以下命令一键写入脚本：

```bash
# 手动将 auto_fan.sh 复制到 /usr/bin/auto_fan.sh
chmod +x /usr/bin/auto_fan.sh

```

### 2. 测试运行

直接在终端执行脚本，查看实时控温日志：

```bash
/usr/bin/auto_fan.sh

```

### 3. 配置开机自启

将脚本注册为 OpenWrt 系统服务：

```bash
cat << 'EOF' > /etc/init.d/auto_fan
#!/bin/sh /etc/rc.common

START=99
STOP=10
USE_PROCD=1

start_service() {
    procd_open_instance
    procd_set_param command /usr/bin/auto_fan.sh
    procd_set_param respawn
    procd_close_instance
}
EOF

chmod +x /etc/init.d/auto_fan
/etc/init.d/auto_fan enable
/etc/init.d/auto_fan start

```

---

## ⚙️ 阶梯控温逻辑

| 挡位 | 温度范围（升挡 / 降挡） | Duty Cycle | 状态/风速 |
| --- | --- | --- | --- |
| **Gear 0** | $< 45^\circ\text{C}$ / $\le 41^\circ\text{C}$ | `40000` | 停转 |
| **Gear 1** | $\ge 45^\circ\text{C}$ / $\le 57^\circ\text{C}$ | `20000` | 中速微风（完全静音） |
| **Gear 2** | $\ge 61^\circ\text{C}$ / $\le 65^\circ\text{C}$ | `10000` | 强力散热 |
| **Gear 3** | $\ge 69^\circ\text{C}$ | `0` | 全速运转 |

*注：降挡温度低于升挡温度（如升挡 45°C，降挡 41°C），防止温度微小波动导致风扇频繁切换。*

---

## 🔍 日志查看

查看后台运行日志：

```bash
logread -e "AutoFan" -f

```

```

```
