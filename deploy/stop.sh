#!/bin/bash
docker stop decor-app 2>/dev/null || true
docker rm decor-app 2>/dev/null || true
