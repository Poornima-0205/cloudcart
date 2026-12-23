#!/bin/bash
set -e
cd /opt/cloudcart
if [ $# -eq 2 ]; then
  BACKEND=$1; FRONTEND=$2
  aws ecr get-login-password --region us-east-1 | docker login -u AWS --password-stdin "${BACKEND%%/*}"
  docker pull "$BACKEND"; docker pull "$FRONTEND"
else
  BACKEND=cloudcart-backend; FRONTEND=cloudcart-frontend
  docker build -t $BACKEND backend
  docker build -t $FRONTEND frontend
fi
docker network inspect cloudcart >/dev/null 2>&1 || docker network create cloudcart
docker rm -f frontend backend 2>/dev/null || true
LOG="--log-driver awslogs --log-opt awslogs-region=us-east-1 --log-opt awslogs-group=/cloudcart"
docker run -d --name backend --network cloudcart --env-file /etc/cloudcart.env --restart unless-stopped $LOG --log-opt awslogs-stream=backend "$BACKEND"
docker run -d --name frontend --network cloudcart -p 80:80 --restart unless-stopped $LOG --log-opt awslogs-stream=frontend "$FRONTEND"
