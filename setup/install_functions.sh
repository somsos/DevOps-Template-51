#!/bin/bash
set -e
#set -x

# this file is thought to be executed from install.sh, at root of the project.


NEW_ENV_FILE=".env"
KEY_DIR="./setup/secrets"
DEP_DATA_DIR="./dep_data"
ENV_EXAMPLE_FILE=".env.example"

function require_supported_platform {
    local ok=0

    # --- glibc check ---
    if ! ldd --version 2>&1 | grep -qi 'gnu libc\|glibc'; then
        echo "[ERROR] Unsupported C library. This script requires glibc." >&2
        echo "        musl-based distributions like Alpine are not supported." >&2
        ok=1
    fi

    # --- systemd check ---
    if ! command -v systemctl &>/dev/null; then
        echo "[ERROR] systemctl not found. This script requires systemd." >&2
        ok=1
    elif [ ! -d /run/systemd/system ]; then
        echo "[ERROR] systemd is not running as PID 1." >&2
        echo "        This script requires a systemd-based Linux distribution." >&2
        ok=1
    fi

    if [ "$ok" -ne 0 ]; then
        echo "" >&2
        echo "Supported platforms: Linux with glibc and systemd" >&2
        echo "  (Debian, Ubuntu, RHEL, Fedora, Rocky, Alma, openSUSE, ...)" >&2
        exit 1
    fi
}


function check_dependencies {
    # check if sudo is available
    if ! command -v bash &> /dev/null; then
        echo "[ERROR] bash command is not available. Please install the necessary packages and try again."
        exit 1
    fi

    if ! command -v sudo &> /dev/null; then
        echo "[ERROR] sudo command is not available. Please install the necessary packages and try again."
        exit 1
    fi

    if ! command -v docker &> /dev/null; then
        echo "[ERROR] Docker is not installed. Please install Docker and try again."
        exit 1
    fi

    require_supported_platform

    if ! docker compose version &> /dev/null; then
        echo "[ERROR] Docker Compose is not installed. Please install Docker Compose and try again."
        exit 1
    fi

    if ! command -v ssh-keygen &> /dev/null; then
        echo "[ERROR] ssh-keygen is not installed. Please install the necessary package (e.g., openssh-client) and try again."
        exit 1
    fi

    if ! command -v nc &> /dev/null; then
        echo "[ERROR] nc (netcat) command is not available. Please install the necessary package (e.g., netcat) and try again."
        exit 1
    fi

    if ! command -v realpath &> /dev/null; then
        echo "[ERROR] realpath command is not available. Please install the necessary package (e.g., coreutils) and try again."
        exit 1
    fi

    if ! command -v getent &> /dev/null; then
        set -x && echo "[ERROR] getent command is not available. Please install the necessary package (e.g., libc-bin) and try again." && set +x
        exit 1
    fi

    if [ ! -e /etc/localtime ]; then
        echo "[ERROR] /etc/localtime does not exist. Time synchronization in containers may not work."
        echo "        To fix it Run: sudo ln -sf /usr/share/zoneinfo/Region/City /etc/localtime (e.g., '.../America/Mexico_City')."
        exit 1
    fi

    if [ ! -e /etc/timezone ]; then
        echo "[ERROR] /etc/timezone does not exist. Some containers may expect this file."
        echo "        To fix it Run: echo 'Region/City' | sudo tee /etc/timezone (e.g., '.../America/Mexico_City')."
        exit 1
    fi
}


function check_repository_state {
    if ! grep -q "MY_DOMAIN=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] MY_DOMAIN variable not set in .env file. Please set the variable and try again."
        exit 1
    fi
    if ! grep -q "DB_SCHEMA=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] DB_SCHEMA variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    
    if ! grep -q "DB_MIG_REPO=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] DB_MIG_REPO variable not set in .env file. Please set the variable and try again."
        exit 1
    fi
    if ! grep -q "BACK_REPO=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] BACK_REPO variable not set in .env file. Please set the variable and try again."
        exit 1
    fi
    if ! grep -q "FRONT_REPO=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] FRONT_REPO variable not set in .env file. Please set the variable and try again."
        exit 1
    fi

    if ! grep -q "IMAGE_MVN=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_MVN variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_JENKINS=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_JENKINS variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_GITEA=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_GITEA variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_JAVA=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_JAVA variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_NODE=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_NODE variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_NGINX=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_NGINX variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_DB=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_DB variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_DB_MIG=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_DB_MIG variable not found in $NEW_ENV_FILE file."
        exit 1
    fi
    if ! grep -q "IMAGE_HTTPD=" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] IMAGE_HTTPD variable not found in $NEW_ENV_FILE file."
        exit 1
    fi

    if [ ! -f "setup/docker-compose-devops.yml" ]; then
        echo "[ERROR] docker-compose-devops.yml file not found in setup directory. Please make sure the file exists and try again."
        exit 1
    fi

    if ! grep -q "reverse-proxy:" setup/docker-compose-devops.yml; then
        echo "[ERROR] reverse-proxy service not found in docker-compose-devops.yml file. Please make sure the service is defined and try again."
        exit 1
    fi

    if ! grep -q "gitea:" setup/docker-compose-devops.yml; then
        echo "[ERROR] gitea service not found in docker-compose-devops.yml file. Please make sure the service is defined and try again."
        exit 1
    fi

    if ! grep -q "jenkins:" setup/docker-compose-devops.yml; then
        echo "[ERROR] jenkins service not found in docker-compose-devops.yml file. Please make sure the service is defined and try again."
        exit 1
    fi

    if [ ! -f "setup/shared/known_hosts" ]; then
        echo "[WARN] known_hosts file not found in setup/shared creating it"
        touch setup/shared/known_hosts
    fi

    git update-index --assume-unchanged setup/shared/known_hosts

    
}



function is_env_file_loaded_or_exit_with_error {
    # check is already loaded
    if [ ! -f $NEW_ENV_FILE ]; then
        echo "[ERROR] $NEW_ENV_FILE file not found."
        exit 1
    fi

    if [ -z "$MY_ENV" ] || [ -z "$MY_DOMAIN" ] || [ -z "$MY_USER" ] || [ -z "$MY_PASS" ] || [ -z "$MY_EMAIL" ] || [ -z "$SHARED_TOKEN" ]; then
        echo "[ERROR] One or more required environment variables are not set. are you sure you have loaded the environment file?"
        exit 1
    fi    
}



function create_env_file_and_load_it {
    if [ -f $NEW_ENV_FILE ]; then
        echo "[INFO] $NEW_ENV_FILE file already exists."
        source $NEW_ENV_FILE
        return
    fi

    if [ ! -f $ENV_EXAMPLE_FILE ]; then
        echo "[ERROR] $ENV_EXAMPLE_FILE file not found. Please create it with the necessary variables."
        exit 1
    fi

    # CAUTION do not use UID or GID name variables because can be confused with
    # the already defined by the system. I got the error "local: UID: readonly variable".
    local UID_TEMP=$(id -u)
    if [ "$UID_TEMP" -eq 0 ]; then
        echo "[ERROR] The script is running as root (UID=0, (id -u)=0). Please run it as a non-root user. The UID must be different from 0."
        exit 1
    fi

    local DOCKER_GID=$(getent group docker | cut -d: -f3)
    if [ -z "$DOCKER_GID" ]; then
        echo "[ERROR] Docker group not found. Please make sure Docker is installed and the docker group exists."
        exit 1
    fi


    read -p "Enter the environment (local, test, qa, stage, PROD): " MY_ENV
    if [[ -z "$MY_ENV" || ! "$MY_ENV" =~ ^(local|test|qa|stage|PROD)$ ]]; then
        echo "[ERROR] Environment is required and must be one of: local, test, qa, stage, PROD."
        exit 1
    fi
    if ! grep -q "MY_ENV=■■■" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] MY_ENV variable not found in $NEW_ENV_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'MY_ENV=■■■'."
        exit 1
    fi



    read -p "Enter the domain (e.g., 'example.com', 'example1-test.com'): " MY_DOMAIN
    if [[ -z "$MY_DOMAIN" || ! "$MY_DOMAIN" =~ ^[a-zA-Z0-9-]{3,16}.[a-zA-Z0-9.-]{2,5}+$ ]]; then
        echo "[ERROR] Domain is required and must be a valid domain name."
        exit 1
    fi
    if ! grep -q "MY_DOMAIN=■■■.■■■" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] MY_DOMAIN variable not found in $NEW_ENV_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'MY_DOMAIN=■■■.■■■'."
        exit 1
    fi



    read -p "Enter the App username: " MY_USER
    if ! [[ "$MY_USER" =~ ^[a-zA-Z0-9]{3,16}+$ ]]; then
        echo "[ERROR] App username must be a valid username (only letters and numbers and between 3 and 16 characters)."
        exit 1
    fi
    if ! grep -q "MY_USER=■■■" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] MY_USER variable not found in $NEW_ENV_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'MY_USER=■■■'."
        exit 1
    fi



    read -s -p "Enter the App password (more than 8 letters): " MY_PASS
    if [[ -z "$MY_PASS" || ! "$MY_PASS" =~ ^[a-zA-Z0-9]{8,16}+$ ]]; then
        echo "[ERROR] App password is required and must be between 8 and 16 characters."
        exit 1
    fi
    if ! grep -q "MY_PASS=■■■" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] MY_PASS variable not found in $NEW_ENV_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'MY_PASS=■■■'."
        exit 1
    fi
    echo ""
    read -s -p "Repeat the App password: " MY_PASS_CONFIRM
    if [[ "$MY_PASS" != "$MY_PASS_CONFIRM" ]]; then
        echo -e "\n[ERROR] Passwords do not match. Please try again."
        exit 1
    fi
    echo ""



    MY_EMAIL="${MY_USER}@mail.com"    
    #read -p "Enter the App email: " MY_EMAIL
    #if [[ -z "$MY_EMAIL" || ! "$MY_EMAIL" =~ ^[a-zA-Z0-9_+-]{2,16}+@[a-zA-Z0-9-]{2,16}+\.[a-zA-Z]{2,16}$ ]]; then
    #    echo "[ERROR] App email is required and must be between 6 and 40 characters, and must be a valid email address."
    #    exit 1
    #fi
    #if ! grep -q "MY_EMAIL=■■■" $ENV_EXAMPLE_FILE; then
    #    echo "[ERROR] MY_EMAIL variable not found in $ENV_EXAMPLE_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'MY_EMAIL=■■■'."
    #    exit 1
    #fi


    SHARED_TOKEN="$(head /dev/urandom | tr -dc A-Za-z0-9 | head -c 6)"
    #read -p "Enter the shared token: " SHARED_TOKEN
    #if [[ -z "$SHARED_TOKEN" || ! "$SHARED_TOKEN" =~ ^[a-zA-Z0-9]{3,16}+$ ]]; then
    #    echo "[ERROR] Shared token is required and must be between 3 and 16 characters and contain only letters and numbers."
    #    exit 1
    #fi
    #if ! grep -q "SHARED_TOKEN=■■■" $ENV_EXAMPLE_FILE; then
    #    echo "[ERROR] SHARED_TOKEN variable not found in $ENV_EXAMPLE_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'SHARED_TOKEN=■■■'."
    #    exit 1
    #fi


    DB_SCHEMA="${MY_USER}1db"
    #read -p "Enter the database schema name: " DB_SCHEMA
    #if [[ -z "$DB_SCHEMA" || ! "$DB_SCHEMA" =~ ^[a-zA-Z0-9]{3,16}+$ ]]; then
    #    echo "[ERROR] Database schema name is required and must be between 3 and 16 characters and contain only letters and numbers."
    #    exit 1
    #fi
    #if ! grep -q "DB_SCHEMA=■■■" $ENV_EXAMPLE_FILE; then
    #    echo "[ERROR] DB_SCHEMA variable not found in $ENV_EXAMPLE_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'DB_SCHEMA=■■■'."
    #    exit 1
    #fi



    # we take the same username in MY_USER for simplicity.
    #read -p "Enter the database username: " DB_USER
    #if [[ -z "$DB_USER" || ! "$DB_USER" =~ ^[a-zA-Z0-9]{3,16}+$ ]]; then
    #    echo "[ERROR] Database username is required and must be less than 40 characters."
    #    exit 1
    #fi
    DB_USER=$MY_USER
    if ! grep -q "DB_USER=■■■" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] DB_USER variable not found in $ENV_EXAMPLE_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'DB_USER=■■■'."
        exit 1
    fi


    
    # we take the same password in MY_PASS for simplicity.
    #read -p "Enter the database password: " DB_PASS
    #if [[ -z "$DB_PASS" || ! "$DB_PASS" =~ ^[a-zA-Z0-9]{3,16}+$ ]]; then
    #    echo "[ERROR] Database password is required and must be less than 40 characters."
    #    exit 1
    #fi
    DB_PASS=$MY_PASS
    if ! grep -q "DB_PASS=■■■" $ENV_EXAMPLE_FILE; then
        echo "[ERROR] DB_PASS variable not found in $ENV_EXAMPLE_FILE file. Please check the $ENV_EXAMPLE_FILE file and make sure it contains the line 'DB_PASS=■■■'."
        exit 1
    fi

    if [ ! -f $NEW_ENV_FILE ]; then
        cp $ENV_EXAMPLE_FILE $NEW_ENV_FILE
        echo "[INFO] Created $NEW_ENV_FILE file from $ENV_EXAMPLE_FILE."
    else
        echo "[ERROR] $NEW_ENV_FILE file already exists. Skipping creation."
        exit 1
    fi

    sed -i "s/MY_ENV=■■■/MY_ENV=$MY_ENV/g" $NEW_ENV_FILE
    sed -i "s/MY_DOMAIN=■■■.■■■/MY_DOMAIN=$MY_DOMAIN/g" $NEW_ENV_FILE
    sed -i "s/MY_USER=■■■/MY_USER=$MY_USER/g" $NEW_ENV_FILE
    sed -i "s/MY_PASS=■■■/MY_PASS=$MY_PASS/g" $NEW_ENV_FILE
    sed -i "s/MY_EMAIL=■■■/MY_EMAIL=$MY_EMAIL/g" $NEW_ENV_FILE
    sed -i "s/SHARED_TOKEN=■■■/SHARED_TOKEN=$SHARED_TOKEN/g" $NEW_ENV_FILE
    sed -i "s/DB_SCHEMA=■■■/DB_SCHEMA=$DB_SCHEMA/g" $NEW_ENV_FILE
    sed -i "s/DB_USER=■■■/DB_USER=$DB_USER/g" $NEW_ENV_FILE
    sed -i "s/DB_PASS=■■■/DB_PASS=$DB_PASS/g" $NEW_ENV_FILE
    sed -i "s/DOCKER_GID=■■■/DOCKER_GID=$DOCKER_GID/g" $NEW_ENV_FILE
    sed -i "s/MY_UID=■■■/MY_UID=$UID_TEMP/g" $NEW_ENV_FILE

    source $NEW_ENV_FILE
}

function download_save_and_load_image {
    is_env_file_loaded_or_exit_with_error
    if [ -z $DEP_DATA_DIR ]; then
        echo "[ERROR] DEP_DATA_DIR variable is not set. Please set it to a valid directory path."
        exit 1
    fi
    if [ ! -d $DEP_DATA_DIR ]; then
        mkdir $DEP_DATA_DIR
    fi
    # check MY_DOMAIN
    if [ -z $MY_DOMAIN ]; then
        echo "[ERROR] MY_DOMAIN variable not set. Please set it in the environment file."
        exit 1
    fi
    

    if [ -z "$1" ]; then
        echo "[ERROR] Image name is required as an argument to the download_save_and_load_image function."
        exit 1
    fi
    if [ -z "$2" ]; then
        echo "[ERROR] .tar name is required as the second argument to the download_save_and_load_image function."
        exit 1
    fi
    IMAGE_NAME=$1
    TAR_FILE_PATH="$DEP_DATA_DIR/$2.tar"

    if docker images --format "{{.Repository}}:{{.Tag}}" | grep -q "^$IMAGE_NAME$"; then
        echo "[INFO] $IMAGE_NAME image is already loaded in Docker. Skipping loading from tar file."
        return
    fi

    if [ -f $TAR_FILE_PATH ]; then
        echo "[INFO] $TAR_FILE_PATH file already exists, loading from tar file."
        docker load --input $TAR_FILE_PATH
        return
    fi

    # The image $IMAGE_DB_MIG is built from a Dockerfile, so we need to build it instead of pulling it from Docker Hub.
    if [ "$IMAGE_NAME" == "$IMAGE_DB_MIG" ]; then
        echo "[INFO] Building local image $IMAGE_DB_MIG."
        if [ -z "$IMAGE_DB_MIG_BASE_LIQUIBASE" ]; then
            echo "[ERROR] IMAGE_DB_MIG_BASE_LIQUIBASE variable not set. Please set it in the environment file."
            exit 1
        fi
        if [ -z "$IMAGE_DB_MIG_BASE_POSTGRES" ]; then
            echo "[ERROR] IMAGE_DB_MIG_BASE_POSTGRES variable not set. Please set it in the environment file."
            exit 1
        fi

        echo "[INFO] Building $IMAGE_NAME image from $DB_DF."
        DB_DF="./app/db/base_db_utils.dockerfile"
        if [ ! -f $DB_DF ]; then
            echo "[ERROR] $DB_DF file not found. Please make sure the file exists and try again."
            exit 1
        fi
        
        docker build -t $IMAGE_NAME -f $DB_DF \
        --build-arg IMAGE_DB_MIG_BASE_LIQUIBASE=$IMAGE_DB_MIG_BASE_LIQUIBASE \
        --build-arg IMAGE_DB_MIG_BASE_POSTGRES=$IMAGE_DB_MIG_BASE_POSTGRES \ 
        ./app/db
        
        docker save --output $TAR_FILE_PATH $IMAGE_NAME
        return
    fi

    echo "[INFO] Pulling $IMAGE_NAME image from Docker Hub."
    if docker pull $IMAGE_NAME; then
        echo "[INFO] $IMAGE_NAME image pulled successfully."
        docker save --output $TAR_FILE_PATH $IMAGE_NAME
    else
        echo "[WARN] The image $IMAGE_NAME could not be pulled."
    fi    

}


function create_ssh_keys {
    if [ ! -d $KEY_DIR ]; then
        mkdir -p $KEY_DIR
    fi
    KEY_FILE="$KEY_DIR/ssh_key.priv"
    if [ -f $KEY_FILE ]; then
        echo "[INFO] SSH private key already exists at $KEY_FILE."
        return
    fi
    ssh-keygen -t ed25519 -N '' -f  $KEY_FILE
    mv $KEY_FILE.pub $KEY_DIR/ssh_key.pub
    sudo chmod 600 $KEY_FILE
    sudo chmod 640 $KEY_DIR/ssh_key.pub

    echo "[INFO] SSH keys generated and saved to $KEY_DIR directory."
}


function add_project_ssh_public_key_to_docker_host_ssh_config {
    is_env_file_loaded_or_exit_with_error
    if [ -z $KEY_DIR ]; then
        echo "[ERROR] KEY_DIR variable not set. Please set it to a valid directory path."
        exit 1
    fi
    PRIV_KEY_FILE="$KEY_DIR/ssh_key.priv"
    PRIV_KEY_FILE=$(realpath $PRIV_KEY_FILE)
    if [ ! -f $PRIV_KEY_FILE ]; then
        echo "[ERROR] SSH private key file not found at $PRIV_KEY_FILE. Please generate the SSH keys first."
        exit 1
    fi

    USER_HOME=$(eval echo ~)
    DOCKER_HOST_SSH_CONFIG_FILE="$USER_HOME/.ssh/config"
    if [ ! -d "$USER_HOME/.ssh" ]; then
        mkdir -p "$USER_HOME/.ssh"
        sudo chmod 744 "$USER_HOME/.ssh"
    fi
    if [ ! -f $DOCKER_HOST_SSH_CONFIG_FILE ]; then
        touch $DOCKER_HOST_SSH_CONFIG_FILE
        sudo chmod 744 $DOCKER_HOST_SSH_CONFIG_FILE
    fi

    GITEA_DOMAIN="gitea.${MY_DOMAIN}"
    HOST_DOES_NOT_EXIST=$(sudo grep -c "Host ${GITEA_DOMAIN}" $DOCKER_HOST_SSH_CONFIG_FILE || true)
    if [[ "$HOST_DOES_NOT_EXIST" -eq 0 ]]; then
        {
            echo ""
            echo "Host ${GITEA_DOMAIN}"
            echo "    HostName gitea.${MY_DOMAIN}"
            echo "    Port 222"
            echo "    User git"
            echo "    IdentityFile $PRIV_KEY_FILE"
        } | sudo tee -a $DOCKER_HOST_SSH_CONFIG_FILE > /dev/null
        echo "[INFO] Added SSH public key to Docker host SSH config."
    else
        echo "[INFO] Docker host SSH config already contains the project SSH public key for $GITEA_DOMAIN."
    fi
}


function add_domain_to_hosts_file {
    if [ -z "$1" ]; then
        echo "[ERROR] Domain name is required as an argument to the add_domain_to_hosts_file function."
        exit 1
    fi
    NEW_DOMAIN=$1
    if ! grep -q "$NEW_DOMAIN" /etc/hosts; then
        echo "127.0.0.1 $NEW_DOMAIN" | sudo tee -a /etc/hosts > /dev/null
        echo "[INFO] Domain $NEW_DOMAIN added to /etc/hosts file."
    else
        echo "[INFO] Domain $NEW_DOMAIN already exists in /etc/hosts file. Skipping adding it."
    fi
}


function install_nexus {
    # uncompress setup/nexus/nexus-pre-initialized.tar.xz to setup/nexus/vol-data
    NEXUS_VOL_DIR="./setup/nexus/vol-data"
    PRE_INITIALIZED_TAR="./setup/nexus/nexus-pre-initialized.tar.xz"
    PRE_INITIALIZED_AND_DOWNLOADED_DEPS_TAR="./dep_data/pre_initialized_nexus_mvn_npm.tar.xz"

    if [ ! -f "$PRE_INITIALIZED_TAR" ]; then
        echo "[ERROR] Nexus pre-initialized tar file not found at $PRE_INITIALIZED_TAR. Please make sure the file exists and try again."
        exit 1
    fi
    if [ ! -d "$NEXUS_VOL_DIR" ]; then
        mkdir -p $NEXUS_VOL_DIR
    fi
    
    if [ ! -n "$(ls -A $NEXUS_VOL_DIR | grep .md -v)" ]; then
        if [ -f "$PRE_INITIALIZED_AND_DOWNLOADED_DEPS_TAR" ]; then
            echo "[INFO] Installing nexus with pre-initialized and maven and npm dependencies pre-downloaded."
            tar -xf $PRE_INITIALIZED_AND_DOWNLOADED_DEPS_TAR -C $NEXUS_VOL_DIR
            echo "[INFO] Nexus pre-initialized and deps pre-downloaded data extracted to $NEXUS_VOL_DIR directory."
        else 
            echo "[INFO] Installing nexus with pre-initialized and maven and npm dependencies pre-downloaded."
            tar -xf $PRE_INITIALIZED_TAR -C $NEXUS_VOL_DIR
            rm -f $NEXUS_VOL_DIR/credentials.txt
            echo "[INFO] Nexus pre-initialized data extracted to $NEXUS_VOL_DIR directory."
        fi
    fi
    
}


function configure_nexus {
    local NEXUS_LOGS_FILE="./setup/nexus/nexus_config.log"
    echo "[INFO] Configuring nexus trough nexus_configurator logs in $NEXUS_LOGS_FILE"
    docker compose --progress plain build nexus_configurator 1> $NEXUS_LOGS_FILE
    docker compose run --rm nexus_configurator 1> $NEXUS_LOGS_FILE
    echo "[INFO] Nexus Configured"
}





function start_and_check_health_devops_service {
    if [ -z "$1" ]; then
        echo "[ERROR] Service name is required as an argument to the start_and_check_health_devops_service function."
        exit 1
    fi
    if [ -z "$MY_DOMAIN" ]; then
        echo "[ERROR] MY_DOMAIN required but not declared."
        exit 1
    fi
    
    SERVICE_NAME=$1
    SERVICE_URL="http://$SERVICE_NAME.$MY_DOMAIN"

    if [ "$SERVICE_NAME" == "nexus" ]; then
        install_nexus
    fi

    
    if docker compose ps --services --filter "status=running" | grep -q "^$SERVICE_NAME$"; then
        echo "[INFO] $SERVICE_NAME already available on \"$SERVICE_URL\"."
        return
    fi

    if [ "$SERVICE_NAME" == "jenkins" ]; then 
        LOGS_FILE="./setup/${SERVICE_NAME}_installation.log"
        echo "[INFO] Installing jenkins, logs in $LOGS_FILE"
        TAR_FILE_PATH="$DEP_DATA_DIR/IMAGE_T51JENKINS.tar"
        if [ ! -f $TAR_FILE_PATH ]; then
            docker compose --progress plain build jenkins &> $LOGS_FILE
        fi
    else
        docker compose --progress plain build $SERVICE_NAME
    fi

    docker compose up -d $SERVICE_NAME

    until curl -I --retry 5 --retry-max-time 30 $SERVICE_URL > /dev/null 2>&1; do
        echo "Waiting for $SERVICE_NAME to be up..."
        sleep 3
    done

    if [ "$SERVICE_NAME" == "nexus" ]; then
        configure_nexus
    fi

    echo "[INFO] URL available: $SERVICE_URL"

}

function clone_repository {
    is_env_file_loaded_or_exit_with_error
    if [ -z "$1" ]; then
        echo "[ERROR] Repository URL is required as the first argument to the clone_repository function."
        exit 1
    fi
    if [ -z "$2" ]; then
        echo "[ERROR] Directory path is required as the second argument to the clone_repository function."
        exit 1
    fi
    ORIGINAL_URL=$1
    GITEA_DOMAIN="gitea.${MY_DOMAIN}"
    MODIFIED_URL=$(echo $ORIGINAL_URL | sed "s|gitea:2222|${GITEA_DOMAIN}:222|g")
    rm -f $2/README_devops.md
    if [ -z "$(ls -A $2)" ]; then
        if GIT_SSH_COMMAND="ssh -o StrictHostKeyChecking=no" git clone -q $MODIFIED_URL $2; then
            echo "[INFO] Repository $MODIFIED_URL cloned successfully."
        else
            echo "[ERROR] Failed to clone repository $MODIFIED_URL. Please check the repository URL and your network connection, then try again."
            exit 1
        fi
    else
        echo "[INFO] Source directory $2 is not empty, skipping cloning."
    fi
}


function start_app_database_service_and_install_schema {
    is_env_file_loaded_or_exit_with_error

    if docker compose ps --services --filter "status=running" | grep -q "^db$"; then
        echo "[INFO] Database already available on \"psql postgresql://$DB_USER:<DB_PASS>@localhost:5001/$DB_SCHEMA\"."
        return
    fi

    docker compose up -d --wait --wait-timeout 30 db
    
    tries=0
    until  nc -zv  localhost $DB_PORT &> /dev/null; do
        echo "[INFO] Waiting for App Database to be up..."
        tries=$((tries + 1))
        if [ $tries -ge 20 ]; then
            echo "[ERROR] App Database did not start within expected time. Please check the Docker containers and try again."
            exit 1
        fi
        sleep 3
    done
    echo "[INFO] Database service available on \"psql postgresql://$DB_USER@localhost:5001/$DB_SCHEMA\" (schema NOT installed yet)."

    LOGS_FILE="./app/db/schema_installation.log"

    docker compose --progress plain build db_utils &> $LOGS_FILE

    echo "[INFO] Installing database schema started, logs in $LOGS_FILE"
    docker compose run -q --rm --name temp db_utils deploy &> $LOGS_FILE
    if [ "$?" != 0 ]; then
        echo "[ERROR] Failed to install database schema. Please check the logs in $LOGS_FILE"
        exit 1
    fi

    echo "[INFO] Database schema $DB_SCHEMA installed successfully."
}

function start_app_backend_service {
    is_env_file_loaded_or_exit_with_error
    local BACK_LOGS_FILE="./app/back/backend_installation.log"
    local BACK_URL="http://api.$MY_DOMAIN"
    if docker compose ps --services --filter "status=running" | grep -q "^back$"; then
        echo "[INFO] Backend already available on \"$BACK_URL/swagger-ui/index.html\"."
        return
    fi

    # CAREFUL: duplicated code in workspace/0_scripts/build_image.sh and setup/install_functions.sh
    echo "[INFO] Building backend service, logs in $BACK_LOGS_FILE"
    docker compose --progress plain build back &> $BACK_LOGS_FILE

    echo "[INFO] Starting backend service"
    docker compose --progress plain up -d --pull never back &>> "$BACK_LOGS_FILE"
    docker compose logs -f --no-color --timestamps back >> "$BACK_LOGS_FILE" 2>&1 &
    local LOGS_PID=$!
    
    echo "[INFO] Checking backend endpoint $BACK_URL/test"
    until curl -I --retry 5 --retry-max-time 5 $BACK_URL/test > /dev/null 2>&1; do
        echo "[INFO] Waiting for App Backend to be up..."
        sleep 3
    done
    kill "$LOGS_PID" 2>/dev/null

    echo "[INFO] URL available: $BACK_URL"
}

function start_app_frontend_service {
    is_env_file_loaded_or_exit_with_error
    local FRONT_LOGS_FILE="./app/front/frontend_installation.log"
    local FRONT_URL="http://$MY_DOMAIN"

    if docker compose ps --services --filter "status=running" | grep -q "^front$"; then
        echo "[INFO] Frontend already available on \"$FRONT_URL\"."
        return
    fi

    echo "[INFO] Building frontend service, logs in $FRONT_LOGS_FILE"
    docker compose --progress plain build front &> $FRONT_LOGS_FILE

    echo "[INFO] Starting frontend service"
    docker compose --progress plain up -d --pull never front &>> "$FRONT_LOGS_FILE"
    docker compose logs -f --no-color --timestamps front >> "$FRONT_LOGS_FILE" 2>&1 &
    local LOGS_PID=$!

    echo "[INFO] Checking frontend endpoint $FRONT_URL"
    until curl -I --retry 5 --retry-max-time 30 $FRONT_URL > /dev/null 2>&1; do
        echo "[INFO] Waiting for App Frontend to be up..."
        sleep 3
    done
    kill "$LOGS_PID" 2>/dev/null

    echo "[INFO] URL available: $FRONT_URL"
}



function set_up_registry {
    if [ -z "$MY_DOMAIN" ]; then
        echo "[ERROR] MY_DOMAIN variable is not set. set_up_registry"
        exit 1
    fi
    if [ -z "$NEXUS_REGISTRY_PORT" ]; then
        echo "[ERROR] NEXUS_REGISTRY_PORT variable is not set. set_up_registry"
        exit 1
    fi
    
    DEMON_CONF="/etc/docker/daemon.json"

    if [ -f $DEMON_CONF ]; then
        sudo rm -f $DEMON_CONF.t51-backup
        sudo mv $DEMON_CONF $DEMON_CONF.t51-backup
        echo "[INFO] daemon.json backup to recreate"
    fi

    sudo touch $DEMON_CONF
    sudo tee $DEMON_CONF > /dev/null << EOF
{
    "insecure-registries": [
        "registry.$MY_DOMAIN:$NEXUS_REGISTRY_PORT"
    ]
}
EOF
    echo "[INFO] daemon.json created"

    sudo systemctl restart docker &> /dev/null
    echo "[INFO] docker restarted to get conf in $DEMON_CONF"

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

    DOCKER_CONFIG_PATH="${DOCKER_CONFIG:-$HOME/.docker}/config.json"            # install_functions.sh
    #DOCKER_CONFIG_PATH="/var/jenkins_home/.docker/config.json"                 # FOR jenkins-entrypoint.sh
    REGISTRY="registry.$MY_DOMAIN:$NEXUS_REGISTRY_PORT"

    if grep -q "$REGISTRY" "$DOCKER_CONFIG_PATH" 2>/dev/null; then
        echo "[INFO] Docker credentials for $REGISTRY already exist. Skipping login."
    else
        echo "$MY_PASS" | docker login "$REGISTRY" -u "$MY_USER" --password-stdin && {
            echo "[INFO] Docker login successful."
            if grep -q "$REGISTRY" "$DOCKER_CONFIG_PATH" 2>/dev/null; then
                echo "[INFO] Docker credentials added in $DOCKER_CONFIG_PATH"
            else 
                echo "[WARN] Docker login success but credentials NOT added in $DOCKER_CONFIG_PATH"
            fi
        } || {
            echo "[WARN] Docker login failed. Please check your credentials and registry status."
        }
    fi
}