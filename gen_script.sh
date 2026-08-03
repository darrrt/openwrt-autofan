cat << 'EOF' > /usr/bin/auto_fan.sh
#!/bin/sh

PWM_DIR="/sys/class/pwm/pwmchip0"
PWM0_DIR="$PWM_DIR/pwm0"
THERMAL_SENSOR="/sys/class/thermal/thermal_zone0/temp"

# 调试日志函数
log_msg() {
    echo "[AutoFan $(date +'%Y-%m-%d %H:%M:%S')] $1"
    logger -t "AutoFan" "$1"
}

log_msg "=== 带防震荡机制的自动风扇控制脚本启动 ==="

# 1. 初始化 PWM 通道
if [ ! -d "$PWM0_DIR" ]; then
    log_msg "未检测到 pwm0，正在导出通道..."
    echo 0 > "$PWM_DIR/export"
    sleep 1
fi

if [ ! -d "$PWM0_DIR" ]; then
    log_msg "错误: 无法导出 $PWM0_DIR，请检查硬件驱动或权限！"
    exit 1
fi

# 2. 设置周期与使能
echo 0 > "$PWM0_DIR/enable" 2>/dev/null
echo 40000 > "$PWM0_DIR/period"
echo 40000 > "$PWM0_DIR/duty_cycle"
echo 1 > "$PWM0_DIR/enable"

CURRENT_DUTY=40000
CURRENT_GEAR=0  # 当前挡位: 0(停转), 1(低速), 2(强力), 3(全速)

get_temp() {
    if [ -f "$THERMAL_SENSOR" ]; then
        raw_temp=$(cat "$THERMAL_SENSOR")
        echo $((raw_temp / 1000))
    else
        echo 0
    fi
}

set_duty() {
    TARGET_DUTY=$1
    if [ "$CURRENT_DUTY" -ne "$TARGET_DUTY" ]; then
        log_msg "【调速触发】切换 Duty Cycle: $TARGET_DUTY (原值: $CURRENT_DUTY)"
        echo "$TARGET_DUTY" > "$PWM0_DIR/duty_cycle" 2>&1
        if [ $? -eq 0 ]; then
            CURRENT_DUTY=$TARGET_DUTY
        else
            log_msg "错误: 写入 duty_cycle 失败！"
        fi
    fi
}

# 3. 主循环（状态机 + 迟滞判定）
while true; do
    TEMP=$(get_temp)
    NEW_GEAR=$CURRENT_GEAR

    # 挡位逻辑: 
    # Gear 0: 静音/停转 (Duty 40000)
    # Gear 1: 中速档    (Duty 20000)
    # Gear 2: 强力档    (Duty 10000)
    # Gear 3: 全速档    (Duty 0)

    case $CURRENT_GEAR in
        0)  # 当前在 Gear 0 (停转/静音)
            if [ "$TEMP" -ge 45 ]; then NEW_GEAR=1; fi
            ;;
        1)  # 当前在 Gear 1 (中速档)
            if [ "$TEMP" -ge 61 ]; then NEW_GEAR=2; 
            elif [ "$TEMP" -le 41 ]; then NEW_GEAR=0; fi  # 降到 41°C 才回落到 Gear 0
            ;;
        2)  # 当前在 Gear 2 (强力档)
            if [ "$TEMP" -ge 69 ]; then NEW_GEAR=3; 
            elif [ "$TEMP" -le 57 ]; then NEW_GEAR=1; fi  # 降到 57°C 才回落到 Gear 1
            ;;
        3)  # 当前在 Gear 3 (全速档)
            if [ "$TEMP" -le 65 ]; then NEW_GEAR=2; fi    # 降到 65°C 才回落到 Gear 2
            ;;
    esac

    # 根据计算出的新挡位映射 Duty
    case $NEW_GEAR in
        0) TARGET=40000 ;;
        1) TARGET=20000 ;;
        2) TARGET=10000 ;;
        3) TARGET=0     ;;
    esac

    if [ "$NEW_GEAR" -ne "$CURRENT_GEAR" ]; then
        log_msg "【挡位变更】温度: ${TEMP}°C | 挡位切换: Gear $CURRENT_GEAR -> Gear $NEW_GEAR"
        CURRENT_GEAR=$NEW_GEAR
    fi

    set_duty $TARGET

    sleep 5
done
EOF

chmod +x /usr/bin/auto_fan.sh
