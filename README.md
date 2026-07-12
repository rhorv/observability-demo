# Observability stack demo (POC)

## Disclaimer

This project is meant to be used as a POC to demo features, examples, and possibilities.

## What this project is

This project implements an LGTM (Loki - logs/events, Grafana - visualization, Tempo - distributed tracing, 
and Mimir - metrics) stack to explore all aspects of service observability, including low level metrics,
business workflows, contracts (SLAs) and tracing.

This project consists of the following parts:
- "data": Default persistent data folder on local disk
- "services": A small minimal java service to provide a subject for observability
- "tools": The LGTM stack itself

## Pre-requisites

First and foremost you will need GNU make.  
If you have that you can run ``make check-deps`` for a rudementary dependency check.   
This will check for things you need (not for specific versions though)

You will definitely need the following things:
- java 25 (tested with openJDK version 25.0.3+9-LTS)
- docker (tested with 29.6.0)
- docker-compose (tested with 5.1.4)
- maven (tested with 3.9.16)
- terraform (tested with 1.15.6)

## How to set the project up

This is mostly about putting the correct configuration in place for your specific needs and 
initialize a starting dataset / topic for our java service

In case your docker daemon isn't running yet, start it now

### 1. Configuration setup for the java service (in ``services/demo``) and its dependencies:
- find the file ``.env.example`` and make a copy under the name ``.env``.
- Make a copy of ``docker/kafka/.env.example`` as ``docker/kafka/.env``
- Make a copy of ``docker/postgres/.env.example`` as ``docker/postgres/.env``

Feel free to change the values to your liking if you want

### 2. Initialize and build the project 

Run ``make init``
This should create a docket network and folders in ``data`` to hold kafka and postgres data.

Run ``make container`` to build the project and make a docker container for it

### 3. Add localhost references to dependent services

Add this to your ``/etc/hosts``:

``127.0.0.1 	kafka``

``127.0.0.1	postgres-db``

### 4. Start dependent services

Run ``make services-start``

This should start postgres and kafka (you should be able to see files created under ``data/kafka`` and ``data/postgres``),
and you should be able to verify kafka, zookeeper, and postgres running using ``docker ps``

### 5. Prepare project dependencies with starting data

- Run ``make db-migrate`` : this should run the db migration and create a small table with 3 rows of test data
- Run ``make kafka-setup`` : this should create your starting topic (you can verify this in the kafka UI as http://localhost:8081)

### 6. Configure the LGTM stack (in ``tools``)

Just like before, make a copy of ``.env.example`` as ``.env``
and run ``make init``. This should create folders for mimir and loki under ``data`` (just like for the service before)

(Note: there is no persistent storage currently configured for grafana and tempo, only mimir and loki)

### 7. Start up the LGTM stack

Run ``make start``
This should start up grafana, alloy, loki, mimir and tempo

You can verify these in ``docker ps``, and in your browser:
- grafana: http://localhost:3000
- mimir: http://localhost:9009
- alloy: http://localhost:12345
- loki: http://localhost:3100/ready
- tempo: http://localhost:3200/ready

### 8. Start up the java service (in ``services/demo``)

Run ``docker-compose up -d`` (in ``services/demo``) to bring the java service online, then visit ``http://localhost:8080``

## How to set the monitoring up

Now that we have our LGTM stack and our java service running, we can set up grafana with dashboards and alerts.
All this is set up as infrastructure-as-code using terraform.

For this section you will also need terraform

### 1. Set up a token for our project

(Note: This is not strictly necessary since grafana is configured for public admin access in the POC)

In ``tools/grafana/terraform``, and run ``terraform init``
Then in ``tools/grafana`` run ``make account``

This should create a service account in grafana and put the token alongside the other persistent data in the ``data`` folder.

### 2. Set up the project dashboards and alerts

In ``serivices/demo``, run ``make terraform-init``
and finally, run ``make deploy-monitoring`` (or ``make dm`` for short)

After this you should be able to see all dashboards and alerts in grafana

## Generating traffic

In order to generate traffic and events, you can use some scripts provided for your convenience, these scripts are very basic

- ``bin/sim-traffic.sh``: will call ``/`` and ``/products`` endpoints continuously
- ``bin/sim-events.sh``: will call 3 other endpoints that put evetns on the kafka topic with the same correlation id
  - ``media_received.v1``: by calling ``/media/received/<id>``
  - ``media_encoded.v1``: by calling ``/media/encoded/<id>``
  - ``media_stored.v1``: by calling ``/media/stored/<id>``

The events are cloudevents formatted simple examples

## Known issues

This POC is not complete, and some things might not work perfectly, these include:
- Some formulas calculating exact percentages or ratios might not be entirely correct
- Dashboards could be combined to provide a better viewing experience
- Configuration might contain things that are not (yet) working, most prominent examples are:
  - synthetic monitoring
  - http response duration buckets
- This POC also obviously does not use any encryption (either at rest, or in transit)
- Many more alerts and visualization can be added, and there are also no notification configured currently

## How to shut things down

To gracefully stop these services:
1. Stop the java service, by running ``docker-compose down`` in ``services/demo``
2. Stop the LGTM stack, by running ``make stop`` in ``tools``
3. Stop the dependent sub services for the java service, by running ``make services-stop`` in ``services/demo``

After this you should see no services running in ``docker ps``


