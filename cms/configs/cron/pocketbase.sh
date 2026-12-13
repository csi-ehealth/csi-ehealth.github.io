#!/bin/bash
# Mantém o PocketBase rodando sem precisar de sudo (substitui o systemd).
# O cron do usuário chama "start" a cada minuto e no boot: se já estiver rodando, não faz nada.
#
# Uso: pocketbase.sh start | stop | restart | status | install-cron | uninstall-cron

CMS_DIR="$HOME/ehealth/cms"
PID_FILE="$CMS_DIR/pocketbase.pid"
LOG_FILE="$CMS_DIR/pocketbase.log"
# Porta 8001: o roteador da UFF mapeia a porta pública 4040 para a 8001 deste servidor
PORT=8001
SCRIPT="$CMS_DIR/pocketbase.sh"

is_running() {
    [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null
}

case "${1:-start}" in
    start)
        is_running && exit 0
        cd "$CMS_DIR" || exit 1
        nohup ./pocketbase serve --http=0.0.0.0:$PORT >> "$LOG_FILE" 2>&1 &
        echo $! > "$PID_FILE"
        echo "PocketBase iniciado (pid $!)"
        ;;
    stop)
        if is_running; then
            kill "$(cat "$PID_FILE")" && echo "PocketBase parado"
        else
            echo "PocketBase não estava rodando"
        fi
        rm -f "$PID_FILE"
        ;;
    restart)
        "$0" stop
        sleep 1
        "$0" start
        ;;
    status)
        if is_running; then
            echo "PocketBase rodando (pid $(cat "$PID_FILE"))"
        else
            echo "PocketBase parado"
            exit 1
        fi
        ;;
    install-cron)
        (crontab -l 2>/dev/null | grep -v "$SCRIPT"
         echo "* * * * * $SCRIPT start"
         echo "@reboot $SCRIPT start") | crontab -
        echo "Cron instalado:"
        crontab -l | grep "$SCRIPT"
        ;;
    uninstall-cron)
        crontab -l 2>/dev/null | grep -v "$SCRIPT" | crontab -
        echo "Cron removido"
        ;;
    *)
        echo "Uso: $0 start | stop | restart | status | install-cron | uninstall-cron"
        exit 1
        ;;
esac
