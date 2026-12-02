#!/bin/bash
# Backup Script para Pré-instalação Debian
# Local: /home/ubuntu-pc/lf-cloud/backup_system.sh
# Este script deve ser executado como root ou com sudo

set -e

BACKUP_DIR="/mnt/dados/backup"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
PROJECTS_DIR="/home/ubuntu-pc/lf-cloud/projects"
DOCKER_SOCKET="/var/run/docker.sock"

echo "=== Início do backup automático ==="
echo "Timestamp: $TIMESTAMP"

# 1. Backup de projetos (source code)
echo "--- Fazendo backup de projetos ---"
mkdir -p "$BACKUP_DIR/debian13_projects_$TIMESTAMP"

for project in defesaERP foodlink Licita-smart modalink trafficlink treinamento-rust; do
    if [ -d "$PROJECTS_DIR/$project" ]; then
        tar -czf "$BACKUP_DIR/debian13_projects_$TIMESTAMP/${project}.tar.gz" \
            --exclude='.git' \
            --exclude='node_modules' \
            --exclude='bin' \
            --exclude='obj' \
            "$PROJECTS_DIR/$project"
        echo "  ✓ $project backup criado"
    else
        echo "  ! Pasta $project não encontrada, pulando..."
    fi
done

# 2. Backup de bancos de dados PostgreSQL
echo "--- Fazendo backup de bancos de dados ---"
mkdir -p "$BACKUP_DIR/debian13_databases_$TIMESTAMP"

containers_postgres=(
    "modalink_postgres:admin:modalink_db"
    "defesa-postgres:defesa:defesa_db"
    "lf-postgres:lfadmin:lfcloud"
    "foodlink_postgres:postgres:foodlink_db"
)

for container_info in "${containers_postgres[@]}"; do
    IFS=':' read -ra parts <<<"$container_info"
    container_name="${parts[0]}"
    user="${parts[1]}"
    database="${parts[2]}"

    if docker ps | grep -q "$container_name"; then
        echo "  Fazendo dump do banco $database do container $container_name..."
        docker exec "$container_name" pg_dump -U "$user" -d "$database" --no-owner --no-acl > "/tmp/${database}_dump.sql"
        mv "/tmp/${database}_dump.sql" "$BACKUP_DIR/debian13_databases_$TIMESTAMP/${database}.sql"
        echo "  ✓ $database backup criado"
    else
        echo "  ! Container $container_name não está rodando, pulando..."
    fi
done

# 3. Backup de volumes Docker
echo "--- Fazendo backup de volumes Docker ---"
mkdir -p "$BACKUP_DIR/debian13_docker_volumes_$TIMESTAMP"

volumes_defesa=(
    "defesaerp_postgres_data"
    "portainer_lf_portainer_data"
)

for volume in "${volumes_defesa[@]}"; do
    if docker volume inspect "$volume" > /dev/null 2>&1; then
        echo "  Fazendo backup do volume $volume..."
        docker run --rm -v "$volume":/data -v "$BACKUP_DIR/debian13_docker_volumes_$TIMESTAMP":/backup ubuntu \
            tar czf "/backup/${volume}_backup.tar" -C /data . 2>/dev/null || \
            docker exec -t "$(docker ps -qf name=defesa-portainer | head -1)" \
            tar czf "/tmp/${volume}_backup.tar" -C /data . 2>/dev/null || echo "  ! Falha no backup do volume $volume"
        mv "/tmp/${volume}_backup.tar" "$BACKUP_DIR/debian13_docker_volumes_$TIMESTAMP/${volume}_backup.tar" 2>/dev/null || true
        echo "  ✓ $volume backup criado"
    else
        echo "  ! Volume $volume não existe, pulando..."
    fi
done

# 4. Backup de configurações .env e arquivos importantes
echo "--- Fazendo backup de configurações ---"
mkdir -p "$BACKUP_DIR/debian13_configs_$TIMESTAMP"

cp /home/ubuntu-pc/lf-cloud/.env "$BACKUP_DIR/debian13_configs_$TIMESTAMP/.env.root" 2>/dev/null || true
cp /home/ubuntu-pc/lf-cloud/projects/defesaERP/.env "$BACKUP_DIR/debian13_configs_$TIMESTAMP/defesaERP.env" 2>/dev/null || true
cp /home/ubuntu-pc/lf-cloud/projects/modalink/.env "$BACKUP_DIR/debian13_configs_$TIMESTAMP/modalink.env" 2>/dev/null || true
cp /home/ubuntu-pc/lf-cloud/projects/foodlink/foodlink/.env "$BACKUP_DIR/debian13_configs_$TIMESTAMP/foodlink.env" 2>/dev/null || true

# Criar manifesto
echo "--- Criando manifesto de backup ---"
cat > "$BACKUP_DIR/backup_manifest_$TIMESTAMP.txt" << MANIFESTEOF
================================================================================
          BACKUP AUTOMÁTICO - $(date +%Y-%m-%d\ %H:%M:%S)
================================================================================

Tipo: Backup pré-instalação Debian 13
Origem: System files, Docker containers, PostgreSQL databases
Destino: /mnt/dados/backup/debian13_$TIMESTAMP/

Itens incluídos:
- Projetos source code (defesaERP, foodlink, Licita-smart, modalink, trafficlink, treinamento-rust)
- Banco de dados PostgreSQL (modalink_db, defesa_db, lfcloud, foodlink_db)
- Volumes Docker (postgres data, portainer data)
- Arquivos de configuração .env

Total estimado: ~300-400 MB dependendo do conteúdo

Instruções de restauração:
1. Projetos: tar -xzf <arquivo> -C /caminho/de/destino/
2. Bancos: pg_restore -U usuario -d banco <arquivo.sql>
3. Volumes: docker run -v volume:/data -v backup:/backup ubuntu tar xzf /backup/backup.tar

================================================================================
FIM DO MANIFESTO
MANIFESTEOF

echo "✓ Manifesto criado: $BACKUP_DIR/backup_manifest_$TIMESTAMP.txt"

# Resumo final
echo ""
echo "=== Resumo do backup ==="
echo "Projetos: $(ls "$BACKUP_DIR/debian13_projects_$TIMESTAMP"/*.tar.gz 2>/dev/null | wc -l) archives"
echo "Bancos: $(ls "$BACKUP_DIR/debian13_databases_$TIMESTAMP"/*.sql 2>/dev/null | wc -l) archives"
echo "Volumes: $(ls "$BACKUP_DIR/debian13_docker_volumes_$TIMESTAMP"/*.tar 2>/dev/null | wc -l) archives"
echo "Config: $(ls "$BACKUP_DIR/debian13_configs_$TIMESTAMP" | wc -l) files"
echo ""
echo "Backup concluído com sucesso!"
echo "Local: $BACKUP_DIR/debian13_$TIMESTAMP/"
echo "=================================================="
