#!/bin/bash
# Shared functions for the other scripts. This is meant to be sourced, and does nothing when run.
#
# Usage: . ./scripts/utils.sh
#
# Options:
#   -h, --help  Show this help and exit
#
# Functions:
#   show_help                                      Print the header comment of the running script
#   handle_help "$@"                               Show the help and exit if -h or --help is among the arguments
#   get_static_domain <site.env>                   Print the domain that a site's static version is published at
#   wait_for_container <name> [timeout]            Wait for a container to be healthy
#   wait_for_containers <timeout> <name>...        Wait for several containers to be running

# Every script's help is its own header comment: everything from the line after #! to the first line that isn't a comment
function show_help {
  awk 'NR == 1 && /^#!/ { next } !/^#/ { exit } { sub(/^# ?/, ""); print }' "$0"
}

function handle_help {
  local arg
  for arg in "$@"
    do
      case "$arg" in -h|--help) show_help ; exit 0 ;; esac
    done
}

# This is STATIC_DOMAIN if site.env sets it, otherwise SITE_DOMAIN. The subshell keeps one site's settings from affecting the next
function get_static_domain {
  (
    STATIC_DOMAIN=
    source "$1" && echo "${STATIC_DOMAIN:-$SITE_DOMAIN}"
  )
}

function wait_for_container {
  container_name=$1
  timeout=$2
  # might need to look up the name outside docker compose
  start_time=`date +%s`
  function get_elapsed {
    current_time=`date +%s`
    echo $((current_time-start_time))
  }
  function check_elapsed {
    [ "$timeout" == "" ] && return 0
    elapsed=`get_elapsed`
    return $((elapsed>=timeout))
  }
  echo -n "Waiting for $container_name... "
  until [ "$(docker inspect -f {{.State.Running}} $(docker compose ps --format '{{.Name}}' ${container_name} 2>/dev/null) 2>/dev/null)" == "true" ]
    do
      sleep 0.5
      check_elapsed || { echo timeout >&2 ; return ; }
    done
  echo -n "started... "
  until [ "$(docker inspect -f {{.State.Health.Status}} $(docker compose ps --format '{{.Name}}' ${container_name} 2>/dev/null) 2>/dev/null)" == "healthy" ]
    do
      sleep 0.5
      check_elapsed || { echo timeout >&2 ; return ; }
    done
  echo "complete"
}

function wait_for_containers {
  timeout=$1
  shift 1
  container_names="$@"
  # might need to look up the name outside docker compose
  start_time=`date +%s`
  function get_elapsed {
    current_time=`date +%s`
    echo $((current_time-start_time))
  }
  function check_elapsed {
    [ "$timeout" == "" ] && return 0
    elapsed=`get_elapsed`
    return $((elapsed>=timeout))
  }
  echo -n "Waiting for $container_names... "
  all_started=
  until [ "$all_started" == "true" ]
    do
      non_started=
      for container_name in $container_names
        do
          container_started="$(docker inspect -f {{.State.Running}} $(docker compose ps --format '{{.Name}}' ${container_name} 2>/dev/null) 2>/dev/null)"
          [ "$container_started" == "true" ] || non_started="$non_started $container_name"
        done
      [ "$non_started" == "" ] && all_started=true
      if [ "$non_started" != "" ]; then
        sleep 0.5
        check_elapsed || { echo timeout still waiting for "$non_started" to start >&2 ; return ; }
      fi
    done
  echo -n "started... "
  all_healthy=
  until [ "$all_healthy" == "true" ]
    do
      non_healthy=
      for container_name in $container_names
        do
          container_healthy="$(docker inspect -f {{.State.Running}} $(docker compose ps --format '{{.Name}}' ${container_name} 2>/dev/null) 2>/dev/null)"
          [ "$container_healthy" == "true" ] || non_healthy="$non_healthy $container_name"
        done
      [ "$non_healthy" == "" ] && all_healthy=true
      if [ "$non_healthy" != "" ]; then
        sleep 0.5
        check_elapsed || { echo timeout still waiting for "$non_healthy" to be healthy >&2 ; return ; }
      fi
    done
  echo "complete"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  handle_help "$@"
fi
