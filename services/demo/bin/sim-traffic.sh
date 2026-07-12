#!/bin/bash

while true;
do
  curl -s http://localhost:8080/ > /dev/null
  curl -s http://localhost:8080/products > /dev/null
  sleep 0.5s
done
