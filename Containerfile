FROM debian:trixie-slim as build-env

ARG DEBIAN_FRONTEND=noninteractive

RUN apt update && apt upgrade -y \
  && apt install -y --no-install-recommends --no-install-suggests curl unzip \
  && apt install -y --no-install-recommends --no-install-suggests build-essential ca-certificates \
  && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

ARG USER=smalltalk
RUN useradd --create-home --shell /bin/bash $USER
ARG HOME="/home/$USER"
WORKDIR $HOME
USER $USER

# Install Pharo Smalltalk
RUN curl -L https://get.pharo.org/64/stable+vm | bash

# Create a Seaside hello world application
RUN $HOME/pharo Pharo.image eval --save "Metacello new \
  baseline: 'Seaside3'; \
  repository: 'github://SeasideSt/Seaside:master/repository'; \
  load."

RUN $HOME/pharo Pharo.image eval --save "WAComponent subclass: #HelloWorld slots: {} classVariables: {} package: 'HelloWorld'" \
  || (cat PharoDebug.log && exit 1)

RUN $HOME/pharo Pharo.image eval --save "(Smalltalk at: #HelloWorld) compile: 'renderContentOn: html html heading: ''Hello World from Seaside!'''" \
  || (cat PharoDebug.log && exit 1)

RUN $HOME/pharo Pharo.image eval --save "WAAdmin register: (Smalltalk at: #HelloWorld) asApplicationAt: 'hello'" \
  || (cat PharoDebug.log && exit 1)

RUN $HOME/pharo Pharo.image eval --save "(WAAdmin defaultDispatcher handlerAt: 'hello') preferenceAt: #sessionClass put: WASession" \
  || (cat PharoDebug.log && exit 1)

RUN $HOME/pharo Pharo.image eval --save "WAAdmin applicationDefaults removeParent: WADevelopmentConfiguration instance" \
  || (cat PharoDebug.log && exit 1)

EXPOSE 8080

HEALTHCHECK --interval=35s --timeout=4s --start-period=60s CMD curl --fail --silent http://127.0.0.1:8080/hello || exit 1

CMD ["/home/smalltalk/pharo", "Pharo.image", "eval", "--no-quit", "ZnZincServerAdaptor startOn: 8080"]
