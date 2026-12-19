################################################################################
## IMPORTANT
##  "back.dockerfile" AND "back_utils.dockerfile" must be synchronized, because they 
##  are the same, but different entrypoints.
##  "back.dockerfile" one is for building and running as in production.
##  "back_utils.dockerfile" the other is for building and running tasks as
##  unit tests, integration tests, etc.
################################################################################

ARG IMAGE_MVN
ARG IMAGE_JAVA

# How to build: "docker build -t template51_backend:0.0.1 . "

# How to run: "docker run -p 8080:8080 template51_backend:0.0.1"


# Dependencies downloader
FROM $IMAGE_MVN AS dep_downloader

# RUN apk add shadow # avoid this so we have less dependencies and necessities
ARG USER_ID=1000
ARG GROUP_ID=1000
RUN (getent passwd ${USER_ID} && userdel -r "$(getent passwd ${USER_ID} | cut -d: -f1)" || true) && \
    (getent group ${GROUP_ID} && groupdel "$(getent group ${GROUP_ID} | cut -d: -f1)" || true) && \
    groupadd -g ${GROUP_ID} user1 && \
    useradd -u ${USER_ID} -g user1 -m -d /home/user1 -s /bin/bash user1

RUN mkdir /opt/template51
WORKDIR /opt/template51

COPY source/common/pom.xml        /opt/template51/common/pom.xml
COPY source/user/pom.xml          /opt/template51/user/pom.xml
COPY source/product/pom.xml       /opt/template51/product/pom.xml
COPY source/adapter/pom.xml       /opt/template51/adapter/pom.xml
COPY source/pom.xml               /opt/template51/pom.xml
COPY source/pom-spring-boot.xml   /opt/template51/pom-spring-boot.xml
COPY mvn-settings.xml             /home/user1/.m2/settings.xml


ARG MY_USER
ARG MY_PASS
ARG NEXUS_IP
ARG NEXUS_HTTP_PORT
RUN test -n "$MY_USER" || (echo "ERROR: MY_USER required." && exit 1)
RUN test -n "$MY_PASS" || (echo "ERROR: MY_PASS required." && exit 1)
RUN test -n "$NEXUS_IP" || (echo "ERROR: NEXUS_IP required." && exit 1)
RUN test -n "$NEXUS_HTTP_PORT" || (echo "ERROR: NEXUS_HTTP_PORT required." && exit 1)

RUN test -f /home/user1/.m2/settings.xml && \
    test $(stat -c%s /home/user1/.m2/settings.xml) -ge 900 \
    || (echo "ERROR: mvn-settings.xml not found or too small." && exit 1)

RUN mkdir -p /home/user1/.m2/repository
RUN chown -R user1:user1 /home/user1/.m2
RUN chown -R user1:user1 /opt/template51
USER user1

# I remove this line, because buildX is required and it's less portable: --mount=type=cache,target=/root/.m2 \
RUN mvn -B -e org.apache.maven.plugins:maven-dependency-plugin:3.1.2:go-offline
  






# Builder
FROM $IMAGE_MVN AS builder

# RUN apk add shadow # avoid this so we have less dependencies and necessities
ARG USER_ID=1000
ARG GROUP_ID=1000
RUN (getent passwd ${USER_ID} && userdel -r "$(getent passwd ${USER_ID} | cut -d: -f1)" || true) && \
    (getent group ${GROUP_ID} && groupdel "$(getent group ${GROUP_ID} | cut -d: -f1)" || true) && \
    groupadd -g ${GROUP_ID} user1 && \
    useradd -u ${USER_ID} -g user1 -m -d /home/user1 -s /bin/bash user1


RUN mkdir /opt/template51
WORKDIR /opt/template51

COPY --from=dep_downloader /home/user1/.m2/repository           /home/user1/.m2/repository
COPY --from=dep_downloader /opt/template51/                     /opt/template51
COPY --from=dep_downloader /opt/template51/pom.xml              /opt/template51/pom.xml
COPY --from=dep_downloader /opt/template51/pom-spring-boot.xml  /opt/template51/pom-spring-boot.xml

COPY source/common/src   /opt/template51/common/src
COPY source/user/src     /opt/template51/user/src
COPY source/product/src  /opt/template51/product/src
COPY source/adapter/src  /opt/template51/adapter/src
COPY mvn-settings.xml    /home/user1/.m2/settings.xml

ARG MY_USER
ARG MY_PASS
ARG NEXUS_IP
ARG NEXUS_HTTP_PORT
RUN test -n "$MY_USER" || (echo "ERROR: MY_USER required." && exit 1)
RUN test -n "$MY_PASS" || (echo "ERROR: MY_PASS required." && exit 1)
RUN test -n "$NEXUS_IP" || (echo "ERROR: NEXUS_IP required." && exit 1)
RUN test -n "$NEXUS_HTTP_PORT" || (echo "ERROR: NEXUS_HTTP_PORT required." && exit 1)

RUN mkdir -p /home/user1/.m2/repository
RUN chown -R user1:user1 /home/user1/.m2
RUN chown -R user1:user1 /opt/template51
USER user1

# DO NOT include this file in a volume because it runs in a DinD
COPY ./back_utils.entrypoint.sh /opt/back_utils.entrypoint.sh

# ##############################################################################
# IMPORTANT: For back_utils.dockerfile from this line to below must be commented
# because the following commands are decided by the "back_utils.entrypoint.sh"
# file
# ##############################################################################

# I remove this line, because buildX is required and it's less portable: "--mount=type=cache,target=/root/.m2 \"
# RUN mvn -B -e clean install -DskipTests


# Runner
# FROM $IMAGE_JAVA AS runner

# RUN mkdir /opt/template51
# WORKDIR /opt/template51

# COPY --from=builder /opt/template51/adapter/target/t51Back*.jar /opt/template51/t51Back.jar

# EXPOSE 8080

# ENTRYPOINT java -Dspring.profiles.active=default,test-docker -jar t51Back.jar


