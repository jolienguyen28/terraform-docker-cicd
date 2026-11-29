terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.2"
    }
  }
}

# Connect Terraform to Docker
provider "docker" {}

# Create a shared Docker network
resource "docker_network" "app_net" {
  name = "secure-app-net"
}

# Build the custom Flask application image
resource "docker_image" "flask_app" {
  name         = "secure-flask-app:latest"
  keep_locally = true

  build {
    context = abspath("${path.module}/app")
  }

  # Rebuild the image when application files change
  triggers = {
    source_hash = sha256(join("", [
      for file in sort(tolist(fileset("${path.module}/app", "**"))) :
      filesha256("${path.module}/app/${file}")
    ]))
  }
}

# Deploy the private Flask backend
resource "docker_container" "flask_app" {
  name  = "app"
  image = docker_image.flask_app.image_id

  networks_advanced {
    name = docker_network.app_net.name
  }

  # No ports block because Flask must remain private
}

# Download the Nginx image
resource "docker_image" "nginx" {
  name         = "nginx:alpine"
  keep_locally = false
}

# Deploy the Nginx reverse proxy
resource "docker_container" "nginx" {
  name  = "nginx-proxy"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.app_net.name
  }

  # Expose Nginx only on the host loopback interface
  ports {
    internal = 80
    external = 8080
    ip       = "127.0.0.1"
  }

  # Bind-mount the custom Nginx configuration
  volumes {
    host_path      = abspath("${path.module}/nginx/nginx.conf")
    container_path = "/etc/nginx/conf.d/default.conf"
    read_only      = true
  }

  # Recreate Nginx when its configuration changes
  labels {
    label = "config.hash"
    value = filesha256("${path.module}/nginx/nginx.conf")
  }

  # Start Flask before Nginx
  depends_on = [docker_container.flask_app]

  # Recreate Nginx if Flask is replaced
  lifecycle {
    replace_triggered_by = [docker_container.flask_app]
  }
}

# Display application URL
output "application_url" {
  description = "URL of the secure web application"
  value       = "http://127.0.0.1:8080"
}

# Display health check URL
output "health_check_url" {
  description = "URL for application health verification"
  value       = "http://127.0.0.1:8080/health"
}

# Display Docker network name
output "network_name" {
  description = "Custom Docker network"
  value       = docker_network.app_net.name
}