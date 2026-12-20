#!/bin/bash

# Detiene el script si se produce algún error
set -e

# Crea la carpeta de certificados si no existe
mkdir -p nginx/certs

# Genera el certificado autofirmado y su clave privada
# Incluye los tres dominios mediante la extensión SAN
MSYS_NO_PATHCONV=1 openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout nginx/certs/novaharvest.key \
    -out nginx/certs/novaharvest.crt \
    -subj "/CN=novaharvest.test" \
    -addext "subjectAltName=DNS:novaharvest.test,DNS:blog.novaharvest.test,DNS:localhost"