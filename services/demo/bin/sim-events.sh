#!/bin/bash

while true;
do
  ID=$(( $(od -An -N4 -tu4 /dev/urandom | awk '{print $1}') % 90000000 + 10000000 ))
  curl -s http://localhost:8080/media/received/$ID > /dev/null
  sleep $(( $(od -An -N4 -tu4 /dev/urandom | awk '{print $1}') % 21 + 10 ))
  curl -s http://localhost:8080/media/encoded/$ID > /dev/null
  sleep $(( $(od -An -N4 -tu4 /dev/urandom | awk '{print $1}') % 11 + 5 ))
  curl -s http://localhost:8080/media/stored/$ID > /dev/null
done
