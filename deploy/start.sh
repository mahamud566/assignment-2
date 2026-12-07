
#!/bin/bash
set -euo pipefail

APP_DIR="/opt/decor-app"
CONTAINER_NAME="decor-app"
APP_PORT="8080"

ENV_FILE="$APP_DIR/deploy.env"

echo "Starting Decor application deployment..."

# Load deployment environment
if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: deploy.env not found!"
    exit 1
fi

source "$ENV_FILE"

# Validate required variables
: "${ECR_REGISTRY:?Missing ECR_REGISTRY}"
: "${ECR_REPOSITORY:?Missing ECR_REPOSITORY}"
: "${IMAGE_TAG:?Missing IMAGE_TAG}"
: "${AWS_REGION:?Missing AWS_REGION}"

IMAGE_URI="${ECR_REGISTRY}/${ECR_REPOSITORY}:${IMAGE_TAG}"

echo "Deploying image: $IMAGE_URI"

# Login to Amazon ECR
aws ecr get-login-password --region "$AWS_REGION" \
  | docker login \
      --username AWS \
      --password-stdin "$ECR_REGISTRY"

# Pull latest deployment image
docker pull "$IMAGE_URI"

# Remove old container if present
docker rm -f "$CONTAINER_NAME" 2>/dev/null || true

# Run new container
docker run -d \
  --name "$CONTAINER_NAME" \
  --restart unless-stopped \
  -p "127.0.0.1:${APP_PORT}:${APP_PORT}" \
  "$IMAGE_URI"

# Configure Nginx reverse proxy
cat > /etc/nginx/sites-available/decor-app <<'NGINX'
server {
    listen 80;
    listen [::]:80;

    server_name _;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINX

# Enable Nginx site
ln -sfn /etc/nginx/sites-available/decor-app \
  /etc/nginx/sites-enabled/decor-app

# Disable default Nginx site
rm -f /etc/nginx/sites-enabled/default

# Test and restart Nginx
nginx -t
systemctl enable nginx
systemctl restart nginx

echo "Decor application deployment completed."

