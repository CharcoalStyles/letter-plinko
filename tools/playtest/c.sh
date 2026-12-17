#!/bin/bash
# Talks to tools/playtest/server.js. Usage: c.sh tap x=270 y=505
# usage: c.sh tap x=1 y=2 ...
cmd=$1; shift; q=$(IFS='&'; echo "$*"); curl -s "http://localhost:9300/$cmd?$q"
