# How to Understand The Whole Project

- [How to Understand The Whole Project](#how-to-understand-the-whole-project)
  - [Resume](#resume)
    - [Overall features](#overall-features)
  - [Terminology](#terminology)
  - [How it works in general](#how-it-works-in-general)
  - [folder-file-naming conventions](#folder-file-naming-conventions)
  - [Folder structure capture list description](#folder-structure-capture-list-description)
  - [Backend](#backend)
    - [Introduction](#introduction)
    - [Why I Chose Spring](#why-i-chose-spring)
    - [How it works the hexagonal architecture](#how-it-works-the-hexagonal-architecture)
    - [How to run project](#how-to-run-project)
      - [In developer mode](#in-developer-mode)
  - [Frontend](#frontend)
    - [Why I choose Angular](#why-i-choose-angular)
    - [modularity through components](#modularity-through-components)

## Resume

T51 is a pre-configured Self-hosted PaaS setup with Jenkins, Gitea, Nexus, and
docker register to build a full application, using Java, Angular and Postgres,
with pre-installed pipelines e.g., deploy and rollback for each of the 3 layers.

It can be used as a productive single host environment, or an acceptance stage
environment to build and upload docker images candidates to a docker registry,
as part of a Kubernetes setup, this last case of use, it can be seen below, as a
planned step to give in the future.

![Next setup proposal](./img/graph-next-setup-proposal.png)

By its design has the possibility to be installed by being online or offline. In
online it uses third-part services as maven, node, docker. And in Offline, for it
just uses files in the filesystem.

The project is composed of the following sub-projects.

1. Essentials: Docker compose and a Nginx service as a reverse-proxy.
2. DevOps: Jenkins, Gitea and Nexus.
3. Database: Postgres and Liquibase for a Evolutionary Database Design.
4. Backend: A RESFul service using Spring boot with Hexagonal architecture.
5. Frontend: Angular with a modularity through components.

The whole project tries to use methodologies, architectures and good practices
as closed possible as described in the following books:

1. Get Your Hands Dirty on Clean Architecture by Tom Hombergs
2. Spring Boot and Angular Hands-on full stack by Devlin Basilan and Seiji Ralph
3. Continuous Delivery Pipelines by Dave Farley.
4. Spring in Action, 6Ed by Craig Walls
5. Clean Code by Robert C. Martin
6. Code That Fits in Your Head by C. Martin
7. articles of Martin Fowler's blog

Here is a little more detailed inter-connections the setup has, so the different
tools can work together.

![Next setup proposal](./img/graph-setup-connections.png)

### Overall features

The more important pipelines are:
- Deploy and Rollback Backend
- Deploy and Rollback Frontend
- Deploy and Rollback Database Migration.

![pipelines workflow](./img/graph-pipelines-workflow-general.png)

Bellow I show an example of how the it works the deploy backend pipeline, others
pipelines have a similar flow.

![common pipelines workflow](./img/graph-pipelines-workflow-details.png)


Proposed workflow using github flow strategy.
![workflow using github flow strategy](./img/graph-github-flow.png)

Also we have other pipelines as the below, showing that any developer who knows
the basics of bash, jenkins, docker, can add any kind of pipelines.

- Database Back-ups and restores
- Docker registry actions as publish and deleting
- Docker actions as restarts and stops



## Terminology

The project is not trying to invent anything new, it just applies already well
known concepts,tools and methodologies, Here is a list of these applied terms.

- `PaaS`: (Platform as a Service) It's a cloud computing model that provides a
  complete, managed environment for developers to build, test, deploy, and
  manage applications, without maintaining the underlying infrastructure.

- `DevOps`: It's a methodology and philosophy that combines software
  development (Dev) and IT operations (Ops) to accelerate delivery. It breaks
  down traditional silos between teams, fostering a culture of shared
  responsibility, communication, and automation throughout the entire
  application lifecycle.

- `CasC and IasC`: (Configuration as Code and Infrastructure as Code) these
  methodologies describe the configuration of a resource, tool, service, system,
  or infrastructure in a code format, allowing it to be stored, versioned, and
  processed similarly to application code.

- `Deterministic`: Predictable results overtime, reduce dependencies that one
  can't control, achieve repeatability via version control and cold start up.

- `Cold start`: This occurs when a new instance (e.g, server, container, or
  function) is initialized from scratch, incurring full initialization overhead
  and resulting in higher latency, but tests repeatability and portability.

- `Warm start`: Reusing an already initialized and cached instance, which allows
  for significantly faster response times because code, dependencies, and
  connections are already loaded, but is easier to make bad assumptions, like
  building on an unregistered change. 

- `Anti-branching` Continuous Integration was invented as an antidote to the
  complexities caused by branching, because the main objective of a branch is to
  hide details and isolate a change from others changes, so I prefer a strategy
  of a single `Trunk/Master branch` and make small changes and continuously
  evaluate them.

- [Evolutionary Database Design by Martin Fowler](https://martinfowler.com/articles/evodb.html)
  This is one of the best well known methodologies to include the changes in a
  database schema inside a DevOps and CasC philosophy.

- `Decouple how it's built and how it's run`: In the case of this project, it's
  proposed to have 2 parts, a unique server docker setup to build, test and
  select the release docker images candidates, and a multi-server Kubernetes
  setup to deploy the selected production candidates, but this last part it's
  outside of the scope of this project (for now).

- `Developing Environments`: These ones include necessary developer tools, like
  automated tests, compilers, detailed logging, etc.

- `Running Environments` Production can fit in this category, which we just
  include the necessary tools to run the application.


## How it works in general

Absolute all changes are saved in the repository, and the repositories are the
central part are the project, because they are taken as the central state of the
project, whatever is in the main branch of the gitea repository is what is
deployed, in other words every time we push a commit, it happens a deploy or a
rollback.

A pipeline follows the next execution path, to explain it I will use the Backend
deploy, because for the other ones follows a pretty similar path.

**1. Jenkins UI:** Using the JCasC a pipeline declared, which just binds a
webhook with the necessary scripts, in the workspace directory.

> These files can be found in ./setup/jenkins/casc/job_---.yaml

```bash
pipelineJob('Backend-Deploy')
  # URL that triggers the pipeline looks like this:
  # http://jenkins/generic-webhook-trigger/invoke?token=t51back-deploy
  triggers ... genericTrigger ... token("t51back-deploy")
  stages {
     # Jenkins's pipelines run scripts in the ./workspace directory 
    stage('1/3: Download') ... 1bd-download.sh
    stage('2/3: Build image') ... 2bd-build-image.sh
    stage('3/3: Deploy') ... 3bd-deploy.sh
```

**2. Gitea repository and workspace directory:** To be easy to test the scripts
used in the jenkins pipelines, I have them in a bound volume, so I can run them
in both shells either docker host or containers.

> These files can be found in ./workspace/---/---.sh

```bash
# Download from repository
git clone --branch main ssh:.../t51devops.git  /t51
git clone --branch main ssh:...../t51back.git  /t51/app/back/source
```

Then I rely in the dockerfile configurations, to define under what conditions
the build and deploy commands are going to happen

> These files can be found in with a postfix ---.dockerfile and these can make
> use of ---.entrypoint.sh as the container starting point.

```bash
# Build
docker compose build back
```

> To configure how the app is going to be deployed I rely in the files
> docker-compose.yml, for example, define environment variables, ports, etc.

```bash
# Deploy
docker compose up -d  back
```

Important to notice/remember the previous docker commands happen inside the 
jenkins pipelines and/or ./workspace/---/---.sh scripts, so we can continue
doing stuff like checking the correct start through reading the application
logs.

```bash
# Check start
MESSAGE_BACK_STARTED="Started AdapterApplication in"
MESSAGE_BACK_FAILED_1="Application run failed"
while read line; do
  if $line ~= $MESSAGE_BACK_STARTED;  echo "Success"; return 0; end
  if $line ~= $MESSAGE_BACK_FAILED_1; echo "Error." ; exit 1  ; end
done < <(docker logs -f back)
```

## folder-file-naming conventions

- `.env` and `.env.example`: These are the main files of our app, they are the
  same, the only difference, is that `.env` is the one we load the variables,
  but it's not included in the repository, because it has sensitive data like
  users and passwords, and `.env.example` is included in the repository to keep
  track of the changes, so can be recreated easily.

- `install.sh`: The idea is that our setup can be installed as any other popular 
  application, as WhatsApp, Wordpress or Jenkins, and if our system can be
  installed with just one command, this prove that our system is portable,
  replicable because we have all the changes included in the repository.
    - `Why an offline install` Using an offline setup to set up an app which
      will live on the internet, might sound without sense.

- `docker-compose-***.yml` It has the docker infrastructure and services
  configurations, in my case I have 3 file.
    - `docker-compose.yml`: Our main configuration, where I include the other
      docker compose files, so I can have them by separated, but share common
      configurations as the network config or shared volumes.
    - `docker-compose-devops.yml`: Here is the necessary services for the
      automaton pipelines, which include Jenkins, Gitea, Nexus, etc.
    - `docker-compose-app.yml`: Here is just the necessary configuration, to run
      our app, e.g., reverse-proxy, database, backend, and Frontend.

- `***.dockerfile`: It has the necessary dependencies and configuration to
  build and run a service, e.g.:
    - `front.dockerfile`: Here I use the image `node:***-alpine***` which has
      the operative system and tooling to build the app, in this case, alpine
      and node, and in a second stage I have the image `nginx:***-alpine***`
      which declares the necessary to run the app, in this case an alpine and
      Nginx.
    - `jenkins-with-docker.dockerfile`: Here is the same idea, but here I build
      and configure the necessary, to start a Jenkins with access docker.socket
      of the docker host.

- `***.entrypoint.sh`: In the case that the service have a complex initial start
  up, so the service has a desire state, here I declare how to archive it, also
  important to notice this is executed by the container, so we have a stable
  state. e.g.
    - `gitea-entrypoint.sh`: As I wanted the service to have a determinate user
      and password, and determinate repositories ready to be cloned, using a
      determinate ssh configuration, it's a complex setup, so all this is done
      in this file.

- `app/***/source`: The source code application on developing, is saved in these
  folders, they are ignored in the repository (.gitignore), because each one has
  its own repository, so we can distinguish which layer needs to be deployed or
  rollbacked.
    - `app/db/source`: It's the source code of the database, in this case, it's
      being used a [Martin Fowler](https://martinfowler.com/articles/evodb.html).
    - `app/back/source`: It's the source code for the backend, in this case, an
      Restful JSON API using Spring framework.
    - `app/front/source`: It's the source code of the frontend, in this case an 
      Angular app.

- `setup/***`: The services configuration and data are saved in these folders,
  as a CasC philosophy is being followed, this requires of several files, each
  one defining a specific part, as are the `.dockerfile` and `entrypoint` files
  e.g..
    - `setup/jenkins/casc/`: Jenkins has it's own CasC plugin, so the required
      files are saved here.
    - `setup/gitea/vol-data/`: I prefer the `bind mounts`, at least for
      creating the setup, it makes easier some tasks, but I think there would
      not be a problem to pass them to named volumes.

- `workspace/`: This could have called pipelines as well, because I save the
  necessary files to create the pipelines, and to be easy to develop them, these
  executables can be executed at host level or container level, of course, in
  the pipelines they will be run in a container to have better control over the
  state, for example.
    - `workspace/Backend-Deploy` Here are the scripts to download, build and
      deploy the necessary, it might be easier to create them using the Jenkins
      UI, but as we are following a `CasC` methodology, making them like that
      there could be unregistered changes that affect the portability.

- `vol-***/0vol-***.md`: On a just cloned repository, there are several folders
  with the prefix *vol-*, and have only one markdown file in them, these folders
  are the container-host bond volumes, and have the markdown so git create the
  folder, otherwise is created by the docker daemon which runs as root, then the
  container might not have root access and that can causes problems, so I avoid
  that problem, making that the folder is created in the repository cloning and
  not in by the docker daemon, e.g. *setup/nexus/vol-data/0vol-data.md* and
  *setup/gitea/vol-config-dir/0vol-config-dir.md*

- `***/README.md`: There are markdown files over here and there, which act like
  comments in a code, they are part of the documentation of the project, which
  explain some folder function or propose.

- `***.drawio`: Diagrams made using [drawio](https://github.com/jgraph/drawio)
  an apache2.0 license electron app, which is compatible with any browser or
  IDE with embedded web apps as VSCode. 


## Folder structure capture list description

I already explained the folder patterns and most important files, now I add a
capture of all the project files, to give a more visual explication.

```yml
*
├── app
│   ├── back # Here are all the files related to the backend app.
│   │   ├── source # The backend repository content
│   │   ├── back.dockerfile # Conf of how to build (maven) and start the app (JRE).
│   │   ├── back_utils.dockerfile # The same as "back.dock..." but just with maven for tasks as testing.
│   │   ├── back_utils.entrypoint.sh # Define how to run the tests (unitary, integration, etc.).
│   │   ├── mvn-settings.xml # We are using nexus as maven-central proxy here we configure this part.
│   │   └── README.md # Backend layer Some important and useful help for the developer.
│   ├── db # Here are all the files related to database and its migrations.
│   │   ├── source # The database-migrations repository content
│   │   ├── db_utils.dockerfile # builds a container with liquibase and a custom entrypoint.
│   │   └── db_utils.entrypoint.sh # # Define how to run the different liquibase commands.
│   ├── front # Here are all the files related to the frontend app.
│   │   ├── source # The frontend repository content
│   │   ├── front.dockerfile # defines the docker image to build and run the frontend.
│   │   └── Dockerfile-nginx.config # I needed a custom conf. so the SPA app worked properly.
│   ├── docker-compose-app.yml # it defines how to run the system as a multi-container app.
│   └── README.md # Some important and useful help for the developer.
├── dep_data # it has heavy dependencies just required if ones want to perform an offline installation, so they are not included in the repository. 
│   ├── docker_installer # necessary docker installers.
│   │   ├── containerd.io_2.2.4-1~ubuntu.24.04~noble_amd64.deb
│   │   ├── docker-ce_29.5.3-1~ubuntu.24.04~noble_amd64.deb
│   │   ├── docker-ce-cli_29.5.3-1~ubuntu.24.04~noble_amd64.deb
│   │   └── docker-compose-plugin_5.1.4-1~ubuntu.24.04~noble_amd64.deb
│   ├── pre_initialized_nexus_mvn_npm.tar.xz # A nexus volume pre-initialized with pre-downloaded nexis, npm etc dependencies.
│   ├── IMAGE_CURL.tar # all the IMAGE_***.tar files are docker images, so we can load them from the filesystem and not from internet, all this images names and version are declared in the .env file.
│   ├── IMAGE_***.tar
│   └── pre_initialized_nexus_mvn_npm.tar.xz # A nexus instance with maven and node dependencies already downloaded.
├── docs # necessary files for the project documentation.
│   ├── img # images and similar files that complement the documentation.
│   ├── ***/***.drawio # Source of the diagram of the proposed GitFlow strategy.
│   ├── *intro_***.md # introductory ordered documentation for developers.
│   ├── TODO.md # High level of list of pending tasks.
│   └── what-I-learned.md # Notes of what I'm learning on the path.
├── setup # All the related to DevOps tooling and dependencies 
│   ├── gitea
│   │   ├── initial_repos # Here I save the repos to add to Gitea on initial the install, so then a developer can clone them.
│   │   │   ├── t51back.tar.xz # backend initial repository
│   │   │   ├── t51devops.tar.xz # DevOps initial repository
│   │   │   ├── t51front.tar.xz # Frontend initial repository
│   │   │   └── t51mig-db.tar.xz # Database migrations initial repository
│   │   ├── vol-config-dir # First bound Gitea volume which has only config files.
│   │   │   ├── 0vol-config-dir.md # dummy file so git creates the folder and not the docker daemon
│   │   │   └── app.ini # Main Gitea config file.
│   │   ├── vol-data # Second bound Gitea volume which all the service files as executables.
│   │   └── gitea-entrypoint.sh # This script checks if the service has the correct state, e.g. if the repo t51back does not exists, uncompress  t51back.tar.xz and creates it.
│   ├── jenkins
│   │   ├── casc # Jenkins has it's own CasC strategy called JCasC, I just followed the Jenkins documentation.
│   │   │   ├── users.yaml # This defines the user credentials to authenticate with.
│   │   │   ├── plugins.txt # List of plugins to be pre-installed in Jenkins
│   │   │   ├── # Here are all the pipelines for our app, so they are created on
│   │   │   ├── # the jenkins start up and we can save and version them.
│   │   │   ├── # I Use them to bind the UI, a high-level script and webhook together,
│   │   │   ├── # because more fine grain logic is saved in bash shell scripts in.
│   │   │   ├── # workspace/***/***.sh
│   │   │   ├── job_backend_deploy.yaml # It calls the necessary scripts to deploy the backend
│   │   │   ├── job_Database-Backup.yaml # It calls the necessary scripts to create a database backup
│   │   │   ├── job_Frontend-Rollback.yaml # It calls the necessary scripts to rollback the frontend.
│   │   │   └──  ...
│   │   ├── jenkins-entrypoint.sh # There were a few thing I could not do using JCasC, e.g., the ssh-git configuration.
│   │   └── jenkins-with-docker.dockerfile # Defines a custom Jenkins image with docker access.
│   ├── nexus
│   │   ├── vol-data # bounded volume
│   │   ├── nexus-entrypoint.sh # Here I create the different
│   │   └── nexus-pre-initialized.tar.xz # I couldn't start a conf without the initial nexus set up it asks at the UI, so I start an instance with this volume content.
│   ├── reverse-proxy
│   │   ├── certs # In case of get a SSL/HTTPS conf the certificates are stored here.
│   │   ├── conf.d
│   │   │   └── default.conf # The Nginx main configuration, now is automatic but might be manual/static.
│   ├── secrets
│   │   ├── README_secrets.md # Dummy file so git creates the folder and not the docker daemon
│   │   ├── ssh_key.priv # ssh private key, generated on install.sh using ssh-keygen
│   │   └── ssh_key.pub # ssh public key, generated on install.sh
│   ├── shared # shared configuration between containers, in this case 2 ssh configuration files.
│   │   ├── known_hosts
│   │   └── ssh_config
│   ├── docker-compose-devops.yml # Multi-container run configuration
│   └── install_functions.sh
├── workspace # Pipelines scripts
│   ├── 0_scripts # helpers and shared functions for pipelines
│   │   ├── build_image.sh
│   │   ├── check_start.sh
│   │   ├── deploy.sh
│   │   └── ...
│   ├── 0_static # static files used by the pipelines
│   │   ├── badge_failing_tests.svg
│   │   └── badge_successful_tests.svg
│   ├── Backend-Deploy
│   │   ├── 1
│   │   ├── 2
│   │   ├── ...N # Generated logs and used files on each pipeline execution.
│   │   └── 3bd-deploy.sh # fine grained pipeline instructions for back deploy
│   ├── Backend-Rollback
│   │   ├── ...
│   ├── Backend-Tests
│   ├── Database-Backup
│   ├── Frontend-Deploy
│   └── ...
├── docker-compose.yml # Main compose file, import others compose.yml files
├── install.sh # script to install and initialize all the project.
└── README.md # Documentation entrypoint that makes reference to other docs.
```



<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->



## Backend



### Introduction

This project is intended to be used as a template for future projects. The
main focus is to provide a pre-built architecture and common features, so
the next project I build won’t start it from zero, and I can take advantage of
at least the architecture, and copy and paste some code snippets.


The idea is to follow a specific architecture and patterns from a specific source
as faithfully as possible, in this case, the book *Get Your Hands Dirty on Clean Architecture by Tom Hombergs*.
This way, if several people work on the same code, they won’t depend on
individuals who might not be available for consultation, but rather on defined
sources and guides, which are much more likely to remain part of the company's
resources. This allows new developers to integrate or replace others using the
same foundation.

### Why I Chose Spring

**DI and IoC**: Dependency Injection (DI) makes it easier to apply Inversion of
Control (IoC), which is an essential part of the family of architectures
based on Clean Architecture by Robert C. Martin, such as Hexagonal Architecture.

**Mature Tools**: Tools like Maven, JUnit, and Hibernate have proven over the
years to be a good fit for enterprise applications. Many developers are already
familiar with them, and there is also a factor of inertia, we can’t just
rebuild projects using new and possibly better tools. We need to keep existing
projects running. These tools focus on features developers really need, such as
modules, libraries, and repositories.

**Reuse of Knowledge**: In my experience, many tools imitate each other in how
they work, making them similar, for example, ASP.NET MVC Core, NestJS, Angular,
Android Dagger, etc. This allows us to reuse knowledge rather than re-learn how
to do the same things. So, we can focus on improving and adding features the
client requires. Reusing code is often very difficult, but reusing knowledge is
easier and more available.


### How it works the hexagonal architecture

As I mentioned in the introduction, I'm doing my best to follow the architecture
defined in the book *Get Your Hands Dirty on Clean Architecture by Tom Hombergs*.  
However, it's important to understand that there are different ways to apply
this architecture, mostly depending on the size of the project. In my case, I’m
following an approach suitable for a medium-sized project. mainly because I have 
limited time.

From the perspective of entities, I’m following this diagram:

![hexagonal architecture](./1_documentation/images/01_hexagonal_architecture_entities.png)

From the perspective of artifacts, I’m following the second column of this
diagram, which shows different ways to apply or evolve the project artifacts:

![artifacts](./1_documentation/images/02_artifacts.png)

The important part here is to keep the logic and domain independent of
dependencies, because the core principle of hexagonal architecture is to
separate the layers like an onion. The center of the onion is the domain and
logic, which should not be aware of the existence of the outer layers.

But theory and practice are not always the same. Here's a diagram of the actual
architecture of this project. It doesn’t follow the book exactly, but the
intention is not to be lazy or negligent. The goal is to meet deadlines and
requirements, given the limited resources as time and knowledge.

I'm also applying other well-known principles not mentioned in the main book,
which are in another secondary books, and I believe will help make the project
easier to maintain, evolve and include people who are not familiar with these
authors.

Here since the point of view of artifacts

![my artifacts](./1_documentation/images/03_my-artifacts.png)

Here since the point of view of entities

![my hexagonal architecture](./1_documentation/images/04_my-architecture.png)

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

### How to run project

#### In developer mode

Set up the docker service if is not running

```shell
sudo systemctl start containerd.service docker.socket docker.service docker
```

Setup a postgres service if there is not one

```shell
docker run --rm --name dev1db1cont \
  -e POSTGRES_DB=dev1db \
  -e POSTGRES_USER=dev1user \
  -e POSTGRES_PASSWORD=dev1pass \
  --network t51Net \
  --ip 172.30.0.50 \
  -p 5003:5432 \
  postgres:18.6-trixie -c log_statement=all
```


N, How to install the schema to local postgres instance.

```shell
cd app/db/source
# Check the credentials match
liquibase update
```


N, Check if the it can connect, using the credentials of the file `.env` file.

```bash
psql -h 127.0.0.1 -p 5003 -U dev1user  -d dev1db
\dt
```

N, Get sure you have the internal dependencies in .m2

```shell
# ALL TOGETHER
cd app/back/source
./back> mvn clean package install -DskipTests
# OR BY PARTS
./back/common> mvn clean package install -DskipTests
./back/user> mvn clean package install -DskipTests
./back/product> mvn clean package install -DskipTests
./back/adapter> mvn clean package install -DskipTests
```

N, Start the project

```shell
# check that the credential match in 
# app/back/source/adapter/src/main/resources/application-development.properties
cd app/back/source/adapter
mvn spring-boot:run -Dspring-boot.run.profiles=default,development

# If using IDE, open the file `adapter/src/main/java/daj/adapter/AdapterApplication.java`
# and it should show a "Run" button.
```







<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->

----

<!--

■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

-->








## Frontend

### Why I choose Angular

Reuse of Knowledge: As an object-oriented programmer, over time, one gets used
to the mental model of objects and their relationships, this same model can be
applied in Java, C#, TypeScript, C++, etc. Using frameworks that are similar to
each other, like rhw use of IoC through DI, which reduces the learning curve and
allows programmers to take greater advantage of their existing experience.

Modules: Angular provides an official and well-defined way to manage modules,
making easier to create loosely coupled code and establish a common workflow
for the team. At the end, a module only needs to be plugged in via its routes
and implement the interfaces required by other modules.

Maturity: Even though there are more performant and modern frameworks out there,
the inertia of Angular and React can't be ignored. Many projects have already
been started with these frameworks, and developers have already learned them.
These projects can't simply be rewritten or relearned just to do the same things
with different tools. What’s more important is to extend and refactor existing
projects, build more client features, and master the tools we already know.

### modularity through components

I'm following the same approach as was described in the book Get Your Hands
Dirty on Clean Architecture by Tom Hombergs in the chapter modularity through
components, where below can see the basic principles.

![component based architecture](./img/front/01_component-based_architecture.png)

Here a more specific example.

![component real example](./img/front/02_component_real_example.png)

The important thing here is to always keep in mind what the modules can and
cannot expose. If there is a dependency between modules, it should only happen
through interfaces stored in another public module component space or at a
higher level of the module.

Because the book is based on how Java Spring works, I have made a few small
adjustments in this application so it aligns better with the way Angular works.

- Instead of using a package or a folder name "api," I use "externals", because
  I believe it's more expressive for someone without context or background,
  making the intended use of this type of architecture clearer.

- The whole application works similarly to a component, but instead of calling
  it externals, I call it 0commons. This serves as an intermediate layer for
  dependencies. In other words, instead of components depending on each other,
  all they depend on 0commons, making relationships less complex and easier to
  understand.

Here is part of the object relation diagram (some parts are finished, others are
pending) of this app to show a summary of the organization of the architecture.
Other modules should follow the same structure.

![My component based architecture approach](./img/front/03_components-and-0commons-component.png)


