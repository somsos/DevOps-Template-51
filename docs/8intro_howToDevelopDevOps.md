# How to develop as a DevOps



- [How to develop as a DevOps](#how-to-develop-as-a-devops)
  - [How to setup SSL/HTTPS](#how-to-setup-sslhttps)
  - [build base-db-utils:latest image](#build-base-db-utilslatest-image)
  - [How to uninstall setup](#how-to-uninstall-setup)
  - [Create toUploadFolder (code.tar.xz and offlineDeps.tar.xz.\* )](#create-touploadfolder-codetarxz-and-offlinedepstarxz-)
  - [How is --code.tar.xz-- and --t51devops.tar.xz-- created](#how-is---codetarxz---and---t51devopstarxz---created)
  - [How is --offlineDeps.tar.xz...-- file created](#how-is---offlinedepstarxz---file-created)
    - [Extraction](#extraction)
    - [Todos los archivos y carpetas](#todos-los-archivos-y-carpetas)
    - [How to create a file IMAGE\_...tar](#how-to-create-a-file-image_tar)
  - [How to create nexus-pre-initialized.tar.xz](#how-to-create-nexus-pre-initializedtarxz)
  - [How to create pre\_initialized\_nexus\_mvn\_npm.tar.xz](#how-to-create-pre_initialized_nexus_mvn_npmtarxz)
  - [Create compressed file for create a repo in gitea](#create-compressed-file-for-create-a-repo-in-gitea)


## How to setup SSL/HTTPS











## build base-db-utils:latest image

```sh
test -f .env && source .env || echo ".env file not found" && \
test -z "$IMAGE_DB_MIG_BASE_LIQUIBASE" && echo "ERROR, required var not found" || echo "$IMAGE_DB_MIG_BASE_LIQUIBASE"
test -z "$IMAGE_DB_MIG_BASE_POSTGRES" && echo "ERROR, required var not found" || echo "$IMAGE_DB_MIG_BASE_POSTGRES"

# It's commented because I removed buildx
docker build -t base_db_utils:latest -f ./app/db/base_db_utils.dockerfile --build-arg IMAGE_DB_MIG_BASE_LIQUIBASE=liquibase:5.0.1-alpine --build-arg IMAGE_DB_MIG_BASE_POSTGRES=postgres:18.6-alpine3.24 ./app/db
docker compose --progress plain build --build-arg IMAGE_DB_MIG=$IMAGE_DB_MIG db_utils

docker run --rm --entrypoint sh db_utils -c 'pg_dump --version && psql --version && ldd /usr/local/bin/pg_dump | grep -i "not found" && find / -iname "*postgresql*.jar" 2>/dev/null'
# OUTPUT expected
# /liquibase/lib/postgresql.jar

```







<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->










## How to uninstall setup

```shell

function t51uninstall {
  set -x

  docker compose --profile all down

  docker volume rm t51_t51DB_vol1

  cd /home/mario/mine/p/t51/

  rm -fv ./.env

  rm -rfv setup/secrets/registry.password setup/secrets/ssh_key.priv setup/secrets/ssh_key.pub setup/gitea/vol-config-dir/app.ini

  sudo rm -rfv setup/jenkins/vol-jenkins_home/ | tail -n5 && git restore setup/jenkins/vol-jenkins_home
  rm -rfv setup/gitea/vol-data | tail -n5 && git restore setup/gitea/vol-data
  rm -rfv setup/nexus/vol-data | tail -n5 && git restore setup/nexus/vol-data/0vol-data.md


  # In case of having these errors:
  #   - "Error response from daemon: RWLayer of container ... is unexpectedly nill"
  docker container prune -f
  docker builder prune -af
  # CAUTION: his will make download again the images.
  docker image prune -af
  #docker buildx prune -af

  result=$(docker images -qa 2>/dev/null)

  if [ -z "$result" ]; then
      echo "No images found"
  else
      echo "Images found"
      docker images -qa | xargs docker rmi
  fi

  # delete the added host
  sudo mv -f ~/.ssh/config ~/.ssh/config.backup
  sudo touch ~/.ssh/config
  
  sudo mv -f ~/.ssh/known_hosts ~/.ssh/known_hosts.backup
  sudo touch ~/.ssh/known_hosts

  sudo mv -f /etc/docker/daemon.json /etc/docker/daemon.json.backup
  sudo touch /etc/docker/daemon.json

  sudo cp -f /etc/hosts /etc/hosts.backup
  sudo sed -i '/\-test\.com/d' /etc/hosts
  sudo sed -i '/\-local\.com/d' /etc/hosts
  sudo sed -i '/api\./d' /etc/hosts
  sudo sed -i '/gitea\./d' /etc/hosts
  sudo sed -i '/jenkins\./d' /etc/hosts
  sudo sed -i '/nexus\./d' /etc/hosts

  DOCKER_AUTH_CONF_1="${DOCKER_CONFIG:-$HOME/.docker}/config.json"
  if [ -f "$DOCKER_AUTH_CONF_1" ]; then 
    sudo mv -fv $DOCKER_AUTH_CONF_1 $DOCKER_AUTH_CONF_1.backup
    # sudo touch $DOCKER_AUTH_CONF_1 # NOT REQUIRED
  fi

  # restart
  sudo systemctl stop docker containerd.service docker.socket docker.service
  sudo systemctl start containerd.service docker.socket docker.service docker

  set +x
}

t51uninstall

# Description: Running "docker compose up ..." gives this error.
# Most probable causes
#   - docker metadata corruption
#   - interrupted container creation
#   - a container references an invalid image layer
#   - Incompatible Docker version state

# docker buildx ls
```



<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->


## Create toUploadFolder (code.tar.xz and offlineDeps.tar.xz.* )











<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->



## How is --code.tar.xz-- and --t51devops.tar.xz-- created

Both are created the same way, the only difference is that one has the .git
folder and the other one doesn't.

```bash

function create_top_tar {
    set -x
    T51_SOURCE_FILES="/home/mario/mine/p/empty_t51"
    TARGET_1="/home/mario/mine/p/t51/dep_data/toUpload"
    TARGET_2="/home/mario/mine/p/t51/setup/gitea/initial_repos"
    if [[ "$1" != "code.tar.xz" && "$1" != "t51devops.tar.xz" ]]; then
         echo "[ERROR] first arg must be code.tar.xz or  t51devops.tar.xz"
        return 1
    fi
    if [ ! -f $T51_SOURCE_FILES/.env.example ]; then
        echo "error: .env.example file not found"
        return 1
    fi
    rm -rfv .env # If the file exists can cause errors

    cd $T51_SOURCE_FILES

    git pull origin main

    if [ "$1" == "t51devops.tar.xz" ]; then
        test -d $TARGET_2 || (echo "error: $TARGET_2 folder not found" &&  exit 1)
        rm -fv $TARGET_2/$1
        tar --exclude='.git' --exclude='t51devops.tar.xz' -cJf $TARGET_2/$1 .
    fi

    if [ "$1" == "code.tar.xz" ]; then
        test -d $TARGET_1 || (echo "error: $TARGET_1 folder not found" &&  exit 1)
        rm -fv $TARGET_1/$1
        tar -cJf $TARGET_1/$1 .
    fi
    set +x
}

create_top_tar "t51devops.tar.xz"

create_top_tar "code.tar.xz"





# To check the uncompressed file, the files must not be inside a root folder,
# the root folder have the files, for example.
cd ../temp/
tar -xJf $T51_TAR -C .
test -d ./.git/ && echo "OK" || echo "SOMETHING IS WRONG"

```

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->


## How is --offlineDeps.tar.xz...-- file created

```shell
cd ./dep_data
test -f ./0dep_data.md && echo "[OK] Continue" || echo "WARN: seems the wrong path"
# IMPORTANT: compare it with the ".env.example" file, it must be all the "IMAGE_***" variables
source ../.env
docker save --output ./IMAGE_MVN.tar $IMAGE_MVN
docker save --output ./IMAGE_JAVA.tar $IMAGE_JAVA
docker save --output ./IMAGE_JENKINS.tar $IMAGE_JENKINS
docker save --output ./IMAGE_NGINX.tar $IMAGE_NGINX
docker save --output ./IMAGE_T51JENKINS.tar $IMAGE_T51JENKINS
docker save --output ./IMAGE_GITEA.tar $IMAGE_GITEA
docker save --output ./IMAGE_NODE.tar $IMAGE_NODE
docker save --output ./IMAGE_REVERSE_PROXY.tar $IMAGE_REVERSE_PROXY
docker save --output ./IMAGE_ACME_COMPANION.tar $IMAGE_ACME_COMPANION
docker save --output ./IMAGE_HTTPD.tar $IMAGE_HTTPD
docker save --output ./IMAGE_NEXUS.tar $IMAGE_NEXUS
docker save --output ./IMAGE_CURL.tar $IMAGE_CURL
docker save --output ./IMAGE_DB.tar $IMAGE_DB
docker save --output ./IMAGE_DB_MIG_BASE_LIQUIBASE.tar $IMAGE_DB_MIG_BASE_LIQUIBASE
docker save --output ./IMAGE_DB_MIG_BASE_POSTGRES.tar $IMAGE_DB_MIG_BASE_POSTGRES
docker save --output ./IMAGE_DB_MIG.tar $IMAGE_DB_MIG

#docker save --output ./IMAGE_T51DB_UTILS.tar db_utils:latest # a new one is generated every deploy, just change the liquibase scripts

# Download the files following the guide https://docs.docker.com/engine/install/ubuntu/#install-from-a-package
# and save them in docker_installer.
# Avoid the file docker-buildx-plugin_<version>_<arch>.deb, because it's not
# required.
# In my case that I downloaded to install it in Ubuntu24.
cd ./dep_data/docker_installer_ubuntu26
wget https://download.docker.com/linux/ubuntu/dists/resolute/pool/stable/amd64/containerd.io_2.4.2-4~ubuntu.26.04~resolute_amd64.deb && \
wget https://download.docker.com/linux/ubuntu/dists/resolute/pool/stable/amd64/docker-ce_29.10.1-1~ubuntu.26.04~resolute_amd64.deb && \
wget https://download.docker.com/linux/ubuntu/dists/resolute/pool/stable/amd64/docker-ce-cli_29.10.1-1~ubuntu.26.04~resolute_amd64.deb && \
wget https://download.docker.com/linux/ubuntu/dists/resolute/pool/stable/amd64/docker-compose-plugin_5.8.0-1~ubuntu.26.04~resolute_amd64.deb


cd ./dep_data/docker_installer_debian13
wget https://download.docker.com/linux/debian/dists/trixie/pool/stable/amd64/containerd.io_2.4.2-3~debian.13~trixie_amd64.deb
wget https://download.docker.com/linux/debian/dists/trixie/pool/stable/amd64/docker-ce_29.9.3-1~debian.13~trixie_amd64.deb
wget https://download.docker.com/linux/debian/dists/trixie/pool/stable/amd64/docker-ce-cli_29.9.3-1~debian.13~trixie_amd64.deb
wget https://download.docker.com/linux/debian/dists/trixie/pool/stable/amd64/docker-compose-plugin_5.7.0-1~debian.13~trixie_amd64.deb
# In a debian13 with internet machine
sudo apt-get update && sudo apt-get install --download-only -o Dir::State::status=/dev/null network-manager git netcat-openbsd curl iptables sudo
cp /var/cache/apt/archives/*.deb .



cd ./dep_data/docker_installer_alma10
sudo dnf download --resolve --alldeps --destdir ./rpms container-selinux
wget https://download.docker.com/linux/rhel/10/x86_64/stable/Packages/containerd.io-2.4.2-3.el10.x86_64.rpm
wget https://download.docker.com/linux/rhel/10/x86_64/stable/Packages/docker-ce-29.9.3-1.el10.x86_64.rpm
wget https://download.docker.com/linux/rhel/10/x86_64/stable/Packages/docker-ce-cli-29.9.3-1.el10.x86_64.rpm
wget https://download.docker.com/linux/rhel/10/x86_64/stable/Packages/docker-compose-plugin-5.7.0-1.el10.x86_64.rpm




cd ./dep_data/docker_installer_fedora44
wget https://download.docker.com/linux/fedora/44/x86_64/stable/Packages/containerd.io-2.4.2-3.fc44.x86_64.rpm
wget https://download.docker.com/linux/fedora/44/x86_64/stable/Packages/docker-ce-29.9.3-1.fc44.x86_64.rpm
wget https://download.docker.com/linux/fedora/44/x86_64/stable/Packages/docker-ce-cli-29.9.3-1.fc44.x86_64.rpm
wget https://download.docker.com/linux/fedora/44/x86_64/stable/Packages/docker-compose-plugin-5.7.0-1.fc44.x86_64.rpm


# Compress
cd ./dep_data
mkdir -v ../temp/
tar cJf - ./* | split -b 1900M - ../temp/offlineDeps.tar.xz.
mv -v ../temp/* ./toUpload
rmdir -v ../temp
```

### Extraction

```sh
cat offlineDeps.tar.xz.a* | tar xJf - -C .
```

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->



### Todos los archivos y carpetas

```yml
./docker_installer_ubuntu/
    containerd.io_2.2.4-1~ubuntu.24.04~noble_amd64.deb
    docker-ce_29.5.3-1~ubuntu.24.04~noble_amd64.deb
    docker-ce-cli_29.5.3-1~ubuntu.24.04~noble_amd64.deb
    docker-compose-plugin_5.1.4-1~ubuntu.24.04~noble_amd64.deb
./docker_installer_fedora/
    containerd.io-2.3.6-1.fc44.x86_64.rpm
    docker-ce-29.8.2-1.fc44.x86_64.rpm
    docker-ce-cli-29.8.2-1.fc44.x86_64.rpm
    docker-compose-plugin-5.6.0-1.fc44.x86_64.rpm
./docker_installer_debian/
    ...
./docker_installer_alma/
    ...
./pre_initialized_nexus_mvn_npm.tar.xz
./IMAGE_DB.tar
./IMAGE_DB_MIG.tar
./IMAGE_ACME_COMPANION.tar
./IMAGE_CURL.tar
./IMAGE_GITEA.tar
./IMAGE_HTTPD.tar
./IMAGE_JAVA.tar
./IMAGE_JENKINS.tar
./IMAGE_MVN.tar
./IMAGE_NEXUS.tar
./IMAGE_NGINX.tar
./IMAGE_NODE.tar
./IMAGE_REGISTRY.tar
./IMAGE_REVERSE_PROXY.tar
./IMAGE_T51DB_UTILS.tar
./IMAGE_T51JENKINS.tar
```


### How to create a file IMAGE_...tar

Just use this command  


```sh
docker save --output <path/file.tar> <IMAGE_NAME>`
```


<!-- 

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

-->

## How to create nexus-pre-initialized.tar.xz

First we need to go to nexus services and make sure or change that admin user
has the default values. So the install.sh script can change the credentials, for
the ones defined by the user.

```sh
DEFAULT_USER="admin"
DEFAULT_PASS="admin123"
```


```sh
T51_ROOT="/home/mario/mine/p/t51"

cd $T51_ROOT/setup/nexus/vol-data/

tar -cJf $T51_ROOT/dep_data/pre_initialized_nexus_mvn_npm.tar.xz .

```





<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

## How to create pre_initialized_nexus_mvn_npm.tar.xz

```bash
# Decide if remove the current folder "setup/nexus/vol-data"
du -sh ./setup/nexus/vol-data
# ~364M	. 
# Remove: rm -rfv setup/nexus/vol-data | tail && mkdir -v setup/nexus/vol-data

# Uncompress the file setup/nexus/nexus-pre-initialized.tar.xz
tar -xf ./setup/nexus/nexus-pre-initialized.tar.xz -C ./setup/nexus/vol-data

# Start the nexus service
test -f setup/nexus/vol-data/db/nexus.mv.db && echo "OK" || echo "Error, somethings is missing"
docker compose up -d nexus

# Get sure that the 
cat .env | grep -E "MY_USER=|MY_PASS="
# MY_USER=admin
# MY_PASS=admin123

# Temporally comment the first block, to avoid create the new user and delete thw old one.
cat setup/nexus/nexus-entrypoint.sh | grep -E "if_new_credentials_work_stop_config|if_old_credentials_do_not_work_exit_failing_conf|create_new_user_with_admin_privileges|delete_default_admin_user"
#if_new_credentials_work_stop_configuration
#if_old_credentials_do_not_work_exit_failing_conf
#create_new_user_with_admin_privileges
#delete_default_admin_user


# Start the configurator
docker compose run --rm nexus_configurator

# Check that the repos conf is correct loking like the output example below
curl -s -u "admin:admin123" http://172.30.0.215:8081/service/rest/v1/repositories | grep -o '"name" *: *"[^"]*"'
# TODO: delete nuget-* repositories that are created by default (nuget = C# repos)
# "name" : "maven-releases"
# "name" : "maven-snapshots"
# "name" : "maven-central"
# "name" : "maven-public"
# "name" : "npm-proxy"
# "name" : "npm-hosted"
# "name" : "npm-public"
# "name" : "docker-hosted"
# "name" : "public-files"


# Download the required dependencies
docker compose build --no-cache back
docker compose build --no-cache back_utils
docker compose run --rm back_utils unitary_tests
docker compose build --no-cache front

# Check again the size of nexus-volume, it should be bigger
du -sh ./setup/nexus/vol-data
# 720M

# Create the file with the new dependencies
cd ./setup/nexus/vol-data
test -f ./etc/nexus.properties && echo "OK" || echo "ERROR"
# Just to be sure Check that the namefile match with the file is looked 
# in install_functions.sh->install_nexus
tar cJf ../../../dep_data/pre_initialized_nexus_mvn_npm.tar.xz .
```







<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->








## Create compressed file for create a repo in gitea

```bash
  R_D="/home/mario/mine/p/empty_t51"
# R_D="/home/mario/mine/p/t51"

S_D="app/back/source/" F_N="t51back.tar.xz"
S_D="app/front/source/" F_N="t51front.tar.xz"
S_D="app/db/source/" F_N="t51mig-db.tar.xz"
F_N="t51devops.tar.xz"



cd $R_D/$S_D
mkdir ../temp/
#Compress
tar --exclude='.git' --exclude='*/target' --exclude='.vscode' --exclude='t51devops.tar.xz' --exclude='README.backup.md' -cJf ../temp/$F_N .


# Check Uncompress
# Note: the files must not be inside a root folder, the root folder have the files
# for example
cd ../temp/
tar -tzf $F_N | grep ".env.example"
# adapter  common  pom-spring-boot.xml  pom.xml  product  README.md  t51back.tar.xz  user
```




but we have two different environments, when we run it
in the docker host, and when we run it in a container. The differences are:

- localhost environment
  - We can as always in a local machine, nothing really changes, just having in
    consideration some details like spring and angular profiles, but nothing
    special.

- containerized environments
  - As I'm using a containerized setup we can use this setup on any machine
    including.
      - **localhost**: We can test our changes using the devops pipelines, which
        is recommendable because one thing is how it behaves in a developer
        machine, which can have unconsidered states, making the unitary tests
        unreliable, but if we use the pipelines we have a more consistent state
        and even the possibility to start the app from zero.
      - **stage**: 

- Container
  - When we run the docker compose command in an container, I assume is for a
    pipeline flow, so I download the code form the repository.

