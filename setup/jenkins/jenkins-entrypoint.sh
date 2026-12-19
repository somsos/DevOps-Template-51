#!/bin/bash
set -e

function add_gitea_to_known_hosts {
    SSH_DIR="/var/jenkins_home/.ssh"
    KNOWN_HOSTS="$SSH_DIR/known_hosts"
    mkdir -p "$SSH_DIR"
    touch "$KNOWN_HOSTS"
    if ssh-keygen -F gitea -f "$KNOWN_HOSTS" > /dev/null; then
        echo "[INFO] gitea already exists in known_hosts"
    else
        echo "[INFO] Adding gitea SSH fingerprint..."

        if ssh-keyscan -p 2222 gitea >> "$KNOWN_HOSTS" 2>/dev/null; then
            echo "[INFO] gitea fingerprint added successfully"
        else
            echo "[WARNING] Could not retrieve gitea SSH fingerprint"
            echo "[WARNING] Jenkins will continue startup"
        fi
    fi
}


# DUPLICATED function in jenkins-entrypoint.sh and/or install_functions.sh
function docker_login_to_registry {
    if [ -z "$MY_USER" ]; then
        echo "[ERROR] MY_USER variable is not set. docker_login_to_registry"
        exit 1
    fi
    if [ -z "$MY_PASS" ]; then
        echo "[ERROR] MY_PASS variable is not set. docker_login_to_registry"
        exit 1
    fi

    #DOCKER_CONFIG_PATH="${DOCKER_CONFIG:-$HOME/.docker}/config.json"           # install_functions.sh
    DOCKER_CONFIG_PATH="/var/jenkins_home/.docker/config.json"                  # FOR jenkins-entrypoint.sh
    REGISTRY="registry.$MY_DOMAIN:$NEXUS_REGISTRY_PORT"

    if grep -q "$REGISTRY" "$DOCKER_CONFIG_PATH" 2>/dev/null; then
        echo "[INFO] Docker credentials for $REGISTRY already exist. Skipping login."
    else
        echo "$MY_PASS" | docker login "$REGISTRY" -u "$MY_USER" --password-stdin && {
            echo "[INFO] Docker login successful."
            if grep -q "$REGISTRY" "$DOCKER_CONFIG_PATH" 2>/dev/null; then
                echo "[INFO] Docker credentials added to $DOCKER_CONFIG_PATH."
            fi
        } || {
            echo "[WARN] Docker login failed. Please check your credentials and registry status."
        }
    fi
}


####### END OF FUNCTION DEFINITIONS #######


docker_login_to_registry

add_gitea_to_known_hosts


exec /usr/bin/tini -- /usr/local/bin/jenkins.sh

