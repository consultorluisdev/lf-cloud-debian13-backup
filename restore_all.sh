#!/bin/bash
# ============================================
# RESTORE ALL - LF Cloud Pós-Instalação Debian 13
# Script automatizado para restaurar tudo após instalação
# ============================================

set -e  # Para o script se algum comando falhar

# Cores para output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  RESTORE ALL - LF Cloud Debian 13${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e ""
echo -e "Este script restaura automaticamente:${NC}"
echo -e "  • Sistema operacional (atualização)"
echo -e "  • Ferramentas essenciais (git, docker, etc.)"
echo -e "  • 6 projetos fonte (.tar.gz backup)"
echo -e "  • 4 bancos de dados PostgreSQL (.sql backup)"
echo -e "  • Arquivos de configuração (.env)"
echo -e ""
echo -e "${YELLOW}Por favor, conecte o HDD /mnt/dados/ antes de continuar.${NC}"
echo -e ""

# 1. Atualizar sistema
echo -e "${YELLOW}[1/7] Atualizando sistema...${NC}"
sudo apt update && sudo apt upgrade -y
echo -e "${GREEN}✓ Sistema atualizado${NC}"
echo -e ""

# 2. Instalar ferramentas essenciais
echo -e "${YELLOW}[2/7] Instalando ferramentas essenciais...${NC}"
sudo apt install -y git docker.io docker-compose pgadmin3 curl wget unzip
sudo usermod -aG docker $USER
newgrp docker
echo -e "${GREEN}✓ Ferramentas instaladas${NC}"
echo -e ""

# 3. Clonar repositório GitHub com scripts
echo -e "${YELLOW}[3/7] Clonando repositório GitHub...${NC}"
git clone https://github.com/consultorluisdev/lf-cloud-debian13-backup.git
cd lf-cloud-debian13-backup
echo -e "${GREEN}✓ Repositório clonado${NC}"
echo -e ""

# 4. Executar script de backup de apoio
echo -e "${YELLOW}[4/7] Executando script de apoio...${NC}"
if [ -f "./backup_system.sh" ]; then
    ./backup_system.sh
    echo -e "${GREEN}✓ Script de apoio executado${NC}"
else
    echo -e "${YELLOW}⚠ Arquivo backup_system.sh não encontrado no repo${NC}"
fi
echo -e ""

# 5. Restaurar projetos fontes dos backups locais
echo -e "${YELLOW}[5/7] Restaurando projetos fontes...${NC}"
cd /home/ubuntu-pc/lf-cloud

PROJECTS=(
    "defesaERP"
    "foodlink"
    "Licita-smart"
    "modalink"
    "trafficlink"
    "treinamento-rust"
)

for project in "${PROJECTS[@]}"; do
    echo -e "  Processando ${YELLOW}$project${NC}..."
    if [ -f "/mnt/dados/backup/debian13_projects/${project}.tar.gz" ]; then
        tar -xzf "/mnt/dados/backup/debian13_projects/${project}.tar.gz" -C /home/ubuntu-pc/lf-cloud/projects/
        echo -e "    ${GREEN}✓ $project restaurado${NC}"
    else
        echo -e "    ${RED}✗ $project NÃO encontrado no backup!${NC}"
        echo -e "    ${YELLOW}   Verifique se o HDD /mnt/dados/ está conectado${NC}"
    fi
done
echo -e "${GREEN}✓ Processo de projetos concluído${NC}"
echo -e ""

# 6. Restaurar bancos de dados PostgreSQL
echo -e "${YELLOW}[6/7] Restaurando bancos de dados...${NC}"
echo -e "   Restaurando dumps PostgreSQL..."
for sql in /mnt/dados/backup/debian13_databases/*.sql; do
    echo -e "    Processando ${YELLOW}$(basename $sql)${NC}..."
    if [ -f "$sql" ]; then
        pg_restore -U lfadmin -d lfcloud "$sql"
        echo -e "      ${GREEN}✓ $(basename $sql) restaurado${NC}"
    else
        echo -e "      ${RED}✗ $(basename $sql) NÃO encontrado!${NC}"
    fi
done
echo -e "${GREEN}✓ Processo de bancos concluído${NC}"
echo -e ""

# 7. Ajustar configurações .env
echo -e "${YELLOW}[7/7] Ajustando configurações .env...${NC}"
echo -e "   Copiando arquivos de configuração..."
cp /mnt/dados/backup/debian13_configs/.env /home/ubuntu-pc/lf-cloud/.env 2>/dev/null
cp /mnt/dados/backup/debian13_configs/defesaERP.env /home/ubuntu-pc/lf-cloud/defesaERP.env 2>/dev/null
cp /mnt/dados/backup/debian13_configs/modalink.env /home/ubuntu-pc/lf-cloud/modalink.env 2>/dev/null
cp /mnt/dados/backup/debian13_configs/foodlink.env /home/ubuntu-pc/lf-cloud/foodlink.env 2>/dev/null

echo -e "  ${GREEN}✓ Arquivos .env copiados${NC}"
echo -e "  ${YELLOW}⚠ IMPORTANTE: Edite os arquivos .env com senhas/URLs corretas${NC}"
echo -e "  ${YELLOW}   Comandos recomendados:${NC}"
echo -e "    nano .env"
echo -e "    nano defesaERP.env"
echo -e "    nano modalink.env"
echo -e "    nano foodlink.env"
echo -e ""

# -------------------------------------------
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  RESTORE CONCLUÍDO COM SUCESSO!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e ""
echo -e "Próximos passos ${YELLOW}manuais${NC}:"
echo -e "  1. ${YELLOW}Editar arquivos .env${NC} com senhas/URLs corretas"
echo -e "  2. ${YELLOW}Iniciar containers Docker${NC}:"
echo -e "     cd /home/ubuntu-pc/lf-cloud/projects/defesaERP"
echo -e "     docker-compose up -d"
echo -e "     # Repetir para os outros projetos..."
echo -e "  3. ${YELLOW}Verificar status:${NC} docker ps -a"
echo -e "  4. ${YELLOW}Testar acessos${NC} nos browsers:"
echo -e "    • Portainer: http://localhost:9000"
echo -e "    • PGAdmin:   http://localhost:5050"
echo -e "    • APIs:      nas portas habituais (8080, 5173, etc.)"
echo -e ""
echo -e "Backup localizado em: /mnt/dados/backup/"
echo -e "Repositório GitHub: https://github.com/consultorluisdev/lf-cloud-debian13-backup"
echo -e ""
echo -e "Para reruns futuros, basta executar:${NC}"
echo -e "  ./restore_all.sh"
echo -e ""
```
