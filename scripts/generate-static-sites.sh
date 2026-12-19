#!/bin/bash
# Generate the static version of every Ghost site, then commit and push the changes.
#
# If a site fails, its changes are not committed, the other sites are still generated, and the exit status is 1.
#
# Usage: ./scripts/generate-static-sites.sh [options]
#
# Options:
#   -h, --help  Show this help and exit
#
# Settings in .env:
#   ENABLE_POST_PATCH_DOMAINS  If set, also run patch-domains.sh on each site
#
# Settings in sites/<domain>/site.env:
#   STATIC_DOMAIN  Domain that the static site is published at, used in its links (default: SITE_DOMAIN)

. "$(dirname "$0")/utils.sh"
handle_help "$@"

script_dir="$(cd "$(dirname "$0")"; pwd)"
root_dir="$(cd "$(dirname "$script_dir")"; pwd)"

SITES_DIR="$root_dir/sites"
STATIC_DIR="$root_dir/static"
SG_STATIC_DIR="/static"
GLOBAL_ENV_FILE="$root_dir/.env"

# Load global environment variables
if [ -f "$GLOBAL_ENV_FILE" ]; then
    source "$GLOBAL_ENV_FILE"
fi

# patch-domains.sh is a fallback for gssg domain replacement failures. Enable it by setting
# ENABLE_POST_PATCH_DOMAINS=1 in .env. See scripts/patch-domains.sh for details.
if [ -n "$ENABLE_POST_PATCH_DOMAINS" ]; then
    . $script_dir/patch-domains.sh
fi

# Make sure the static directory exists
mkdir -p "$STATIC_DIR"

# Function to generate static site for a Ghost instance
generate_static_site() {
    local site_dir=$1
    local env_file="$site_dir/site.env"
    
    # Check if site.env file exists
    if [ ! -f "$env_file" ]; then
        echo "Warning: Environment file $env_file not found, skipping..."
        return
    fi
    
    # Load environment variables
    set -a
    source "$env_file"
    set +a
    
    local site_domain="$SITE_DOMAIN"
    local site_name="$SITE_NAME"
    local static_domain="$(get_static_domain "$env_file")"
    local local_output_dir="$STATIC_DIR/$site_domain"
    local sg_output_dir="$SG_STATIC_DIR/$site_domain"
    
    echo "Generating static site for $site_domain, to be published at $static_domain..."
    
    # Create output directory if it doesn't exist
    echo "Creating $sg_output_dir"
    docker exec -u "${STATIC_USER:=appuser}" static-generator mkdir -p "$sg_output_dir"
    
    # Use docker exec to run the static site generator in the container
    echo "Running gssg"
    GHOST_DOMAIN=${GHOST_PREFIX}${GHOST_PREFIX:+.}$SITE_DOMAIN
    GHOST_CONTAINER="ghost_${site_name}"
    docker exec -u "${STATIC_USER:=appuser}" static-generator gssg --domain "https://$GHOST_DOMAIN" --productionDomain "https://$static_domain" --fetchDomain "http://${GHOST_CONTAINER}:2368" --dest "$sg_output_dir" --avoid-https --use-wpull || {
        echo "Error: generating the static site for $site_domain failed; not committing it" >&2
        failed_sites="$failed_sites $site_domain"
        return
    }
    
    echo "Static site for $site_domain generated in $local_output_dir"
    if [ -n "$ENABLE_POST_PATCH_DOMAINS" ]; then
        patch_static_site "$site_domain"
    fi

    # Update Git repository for the static site
    if [ -d "$local_output_dir" ]; then
        echo "Using static-generator container to update Git repository for $site_domain..."
        docker exec -t -u "${STATIC_USER:=appuser}" static-generator /scripts/update-git-repository.sh "$site_domain" || failed_sites="$failed_sites $site_domain"
        echo done
    fi
}

failed_sites=""

# Process all site directories
if [ -d "$SITES_DIR" ]; then
    echo "Processing sites in $SITES_DIR..."
    
    # Find all site.env files in subdirectories of SITES_DIR
    while read -r env_file; do
        site_dir=$(dirname "$env_file")
        generate_static_site "$site_dir"
    done < <(find "$SITES_DIR" -type f -name "site.env")
else
    echo "Error: Sites directory $SITES_DIR not found!"
    exit 1
fi

if [ -n "$failed_sites" ]; then
    echo "Error: static site generation failed for:$failed_sites" >&2
    exit 1
fi

echo "Static site generation complete."
