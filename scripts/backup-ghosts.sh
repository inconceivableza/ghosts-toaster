#!/bin/bash
# Back up the databases and content of all Ghost sites, to backups/<date>/.
#
# Run it from the project root.
#
# Usage: ./scripts/backup-ghosts.sh [options]
#
# Options:
#   -h, --help  Show this help and exit

. "$(dirname "$0")/utils.sh"
handle_help "$@"

# Set backup directory with current date
BACKUP_DIR="backups/$(date +%Y-%m-%d)"
mkdir -p $BACKUP_DIR

# Back up MySQL
echo "Backing up all databases..."
MYSQL_ROOT_PASSWORD=$(grep MYSQL_ROOT_PASSWORD .secrets | cut -d= -f2)
databases=`docker exec mysql mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SHOW DATABASES;" | grep -v "Database\|information_schema\|performance_schema\|mysql\|sys"`
for database in $databases; do
  echo "Backing up database: $database"
  docker exec mysql mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --databases "$database" > "$BACKUP_DIR/$database.sql"
done

# Back up Ghost content
echo "Backing up all Ghost content..."
for site in $(grep SITE_NAME= sites/*/site.env | cut -d= -f2); do
  echo "- Backing up content for $site..."
  mkdir -p $BACKUP_DIR/ghost_content_$site
  docker run --rm \
    -v ghosts-toaster_ghost_content_$site:/source \
    -v $(pwd)/$BACKUP_DIR/ghost_content_$site:/backup \
    alpine tar -czf /backup/content.tar.gz -C /source .
done

echo "Backup completed in $BACKUP_DIR"
