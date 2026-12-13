.PHONY: local front/serve cms/local/start cms/local/superuser

# Sobe CMS (8090) e site (8000) juntos. Ctrl+C para os dois
local:
	@echo "Site: http://localhost:8000/index.html"
	@echo "CMS:  http://127.0.0.1:8090/_/"
	@$(MAKE) --no-print-directory -j2 cms/local/start front/serve

front/serve:
	python3 -m http.server 8000

cms/local/start:
	./cms/pocketbase serve --http=127.0.0.1:8090

# Cria (ou atualiza) o login do painel do CMS local
# Uso: make cms/local/superuser EMAIL=voce@email.com PASSWORD=suasenha123
cms/local/superuser:
	@test -n "$(EMAIL)" -a -n "$(PASSWORD)" || (echo "Uso: make cms/local/superuser EMAIL=voce@email.com PASSWORD=suasenha123" && exit 1)
	./cms/pocketbase superuser upsert "$(EMAIL)" "$(PASSWORD)"

cms/remote/connect:
	cd ./cms && ssh -i "ehealth-server.pem" ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com

cms/remote/setup:
	scp -i "cms/ehealth-server.pem" cms/pocketbase ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com:~/

cms/remote/update-data:
	scp -i "cms/ehealth-server.pem" -r cms/pb_migrations ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com:~/
	scp -i "cms/ehealth-server.pem" -r cms/pb_data ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com:~/

cms/remote/update-hooks:
	scp -i "cms/ehealth-server.pem" -r cms/pb_hooks ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com:~/

cms/remote/start:
	cd ./cms && ssh -i "ehealth-server.pem" ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com "./pocketbase serve --http='127.0.0.1:8090' --hooks"

ec2/update/systemmd/pocketbase:
	scp -i "cms/ehealth-server.pem" cms/configs/systemd/pocketbase.service ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com:~/
	ssh -i "cms/ehealth-server.pem" ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com "sudo mv ~/pocketbase.service /etc/systemd/system/pocketbase.service && sudo systemctl daemon-reload && sudo systemctl restart pocketbase"

ec2/update/nginx/sites-enabled/default:
	scp -i "cms/ehealth-server.pem" cms/configs/nginx/sites-enabled/default ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com:~/
	ssh -i "cms/ehealth-server.pem" ubuntu@ec2-13-59-167-175.us-east-2.compute.amazonaws.com "sudo mv ~/default /etc/nginx/sites-enabled/default && sudo systemctl reload nginx"


# Variáveis para facilitar a manutenção
UFF_HOST = uff
CMS_DIR = ./cms
SYSTEMD_DIR = ./cms/configs/systemd
PROJECT_REMOTE_HOME = /home/tespanha
PROJECT_REMOTE_PATH = ~/ehealth
PROJECT_REMOTE_CMS_PATH = $(PROJECT_REMOTE_PATH)/cms
PROJECT_REMOTE_SYSTEMD_CONFIG_PATH = /etc/systemd/system/pocketbase.service


.PHONY: cms/remote/uff/connect cms/remote/uff/setup cms/remote/uff/update-data cms/remote/uff/start

# Conectar direto (o SSH faz o pulo sozinho, pois configuramos o .ssh/config. Ver mais informações no README)
cms/remote/uff/connect:
	ssh $(UFF_HOST)

# Transferir o executável do PocketBase
cms/remote/uff/setup:
	scp $(CMS_DIR)/pocketbase $(UFF_HOST):$(PROJECT_REMOTE_CMS_PATH)/

# Transferir os dados, migrações e hooks
cms/remote/uff/update-all:
	scp -r $(CMS_DIR)/pb_migrations $(UFF_HOST):$(PROJECT_REMOTE_CMS_PATH)/
	scp -r $(CMS_DIR)/pb_data $(UFF_HOST):$(PROJECT_REMOTE_CMS_PATH)/
	scp -r $(CMS_DIR)/pb_hooks $(UFF_HOST):$(PROJECT_REMOTE_CMS_PATH)/

# Iniciar o PocketBase remotamente de forma não resiliente
cms/remote/uff/start:
	ssh $(UFF_HOST) "$(PROJECT_REMOTE_CMS_PATH)/pocketbase serve --http='0.0.0.0:8001'"

# Configurar o PocketBase como um serviço do systemd
cms/remote/uff/systemd/update:
	@echo "Enviando arquivos de configuração..."
	@scp ./cms/configs/systemd/pocketbase.service $(UFF_HOST):~/
	@scp $(SYSTEMD_DIR)/deploy-pocketbase-systemd.sh $(UFF_HOST):~/
	@echo "Executando script de instalação..."
	ssh -t $(UFF_HOST) "sudo bash ~/deploy-pocketbase-systemd.sh"
	
cms/remote/uff/systemd/status:
	ssh $(UFF_HOST) "sudo systemctl status pocketbase"

cms/remote/uff/systemd/start:
	ssh $(UFF_HOST) "sudo systemctl start pocketbase"

cms/remote/uff/systemd/logs:
	ssh $(UFF_HOST) "sudo journalctl -u pocketbase -f"

cms/remote/uff/tunnel:
	ssh -N -L 8001:localhost:8001 $(UFF_HOST)


# ---- Alternativa ao systemd, sem sudo: PocketBase mantido de pé pelo cron do usuário ----
# Usa o mesmo servidor ($(UFF_HOST)) e pasta ($(PROJECT_REMOTE_CMS_PATH)) dos comandos acima.
# Script usado no servidor: cms/configs/cron/pocketbase.sh
# Não use junto com o systemd: os dois disputam a porta 8001.
REMOTE_PB_SCRIPT = $(PROJECT_REMOTE_CMS_PATH)/pocketbase.sh

.PHONY: cms/remote/uff/cron/install cms/remote/uff/cron/uninstall cms/remote/uff/cron/start cms/remote/uff/cron/stop cms/remote/uff/cron/restart cms/remote/uff/cron/status cms/remote/uff/cron/logs cms/remote/uff/cron/deploy

# Envia o script, instala o cron (a cada minuto e no boot) e sobe o CMS
cms/remote/uff/cron/install:
	scp ./cms/configs/cron/pocketbase.sh $(UFF_HOST):$(PROJECT_REMOTE_CMS_PATH)/
	ssh $(UFF_HOST) "chmod +x $(REMOTE_PB_SCRIPT) && $(REMOTE_PB_SCRIPT) install-cron && $(REMOTE_PB_SCRIPT) start"

cms/remote/uff/cron/uninstall:
	ssh $(UFF_HOST) "$(REMOTE_PB_SCRIPT) uninstall-cron && $(REMOTE_PB_SCRIPT) stop"

cms/remote/uff/cron/start:
	ssh $(UFF_HOST) "$(REMOTE_PB_SCRIPT) start"

cms/remote/uff/cron/stop:
	ssh $(UFF_HOST) "$(REMOTE_PB_SCRIPT) stop"

cms/remote/uff/cron/restart:
	ssh $(UFF_HOST) "$(REMOTE_PB_SCRIPT) restart"

cms/remote/uff/cron/status:
	ssh $(UFF_HOST) "$(REMOTE_PB_SCRIPT) status"

cms/remote/uff/cron/logs:
	ssh $(UFF_HOST) "tail -f $(PROJECT_REMOTE_CMS_PATH)/pocketbase.log"

# Para o CMS (e o cron, para ele não religar no meio), roda o update-all e sobe de novo
cms/remote/uff/cron/deploy:
	-$(MAKE) --no-print-directory cms/remote/uff/cron/uninstall
	$(MAKE) --no-print-directory cms/remote/uff/update-all
	$(MAKE) --no-print-directory cms/remote/uff/cron/install

# ---- Site: o PocketBase serve os arquivos estáticos da pasta pb_public (mesma porta do CMS) ----
.PHONY: cms/remote/uff/site/update

# Envia o site para ~/ehealth/cms/pb_public. Público: http://200.156.91.194:4040/index.html
cms/remote/uff/site/update:
	ssh $(UFF_HOST) "mkdir -p $(PROJECT_REMOTE_CMS_PATH)/pb_public"
	scp -r ./*.html ./js ./style $(UFF_HOST):$(PROJECT_REMOTE_CMS_PATH)/pb_public/
