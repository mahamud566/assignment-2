
#!/bin/bash
set -e

CONTAINER_NAME="decor-app"

echo "Validating Decor application..."

# Check container is running
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
    echo "ERROR: Decor container is not running!"
    docker logs "$CONTAINER_NAME" || true
    exit 1
fi

# Check application port
for i in {1..12}; do
    if curl -fsS http://127.0.0.1:8080/ >/dev/null; then
        echo "Application is responding on port 8080."
        break
    fi

    echo "Waiting for application... attempt $i"
    sleep 5
done

# Final application check
curl -f http://127.0.0.1:8080/ >/dev/null

# Check Nginx
systemctl is-active --quiet nginx

# Check Nginx reverse proxy
curl -f http://127.0.0.1/ >/dev/null

echo "SUCCESS: Decor application and Nginx are healthy."
