FROM debian:trixie-slim as build-env

ARG DEBIAN_FRONTEND=noninteractive

RUN apt update && apt upgrade -y \
  && apt install -y --no-install-recommends --no-install-suggests curl unzip \
  && apt install -y --no-install-recommends --no-install-suggests ca-certificates libssl3 libuuid1 libc6 \
  && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

ARG USER=smalltalk
RUN useradd --create-home --shell /bin/bash $USER
ARG HOME="/home/$USER"
WORKDIR $HOME
USER $USER

# Download the latest stable 64-Bit Pharo image and headless VM via ZeroConf
RUN curl -L https://get.pharo.org | bash

# Create a Seaside HelloWorld application
RUN echo 'Metacello new baseline: '\''Seaside3'\''; repository: '\''github://SeasideSt/Seaside:master/repository'\''; load. Smalltalk snapshot: true andQuit: true.' > load-seaside.st \
  && ./pharo --headless Pharo.image st load-seaside.st

# Define SeasideHelloWorld
RUN echo "WAComponent subclass: #SeasideHelloWorld\n instanceVariableNames: ''\n classVariableNames: ''\n package: 'HelloWorld-Seaside'.!\n\nSeasideHelloWorld compile: 'renderContentOn: html\n html heading: ''Hello, World from Smalltalk Seaside''.\n html paragraph: ''Running headless on Pharo and Debian Trixie.''.\n html paragraph: ''Smalltalk version: '', SystemVersion current printString.\n html paragraph: ''Seaside version: '', (WARequestContext package packageVersion ifNil: [''unknown'']) asString.'.\n\nWAAdmin register: SeasideHelloWorld asApplicationAt: 'hello'.\nWADispatcher default defaultName: 'hello'.\n\nSmalltalk snapshot: true andQuit: true.!" > create-app.st \
  && ./pharo --headless Pharo.image st create-app.st

EXPOSE 8080

HEALTHCHECK --interval=35s --timeout=4s --start-period=60s CMD curl --fail --silent http://127.0.0.1:8080/hello || exit 1

CMD ["/home/smalltalk/pharo", "--headless", "Pharo.image", "eval", "--no-quit", "Transcript show: 'Smalltalk version: ', SystemVersion current printString; cr. Transcript show: 'Seaside version: ', (WARequestContext package packageVersion ifNil: ['unknown']); cr. ZnZincServerAdaptor startOn: 8080"]
