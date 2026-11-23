# Serves the signed Android APK at /download/BizConnect.apk; the BE server Compose runs it behind Traefik.
# The workflow Mobile CI copies the release APK next to this file before building.
FROM nginx:1.28-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY BizConnect.apk /usr/share/nginx/html/download/BizConnect.apk
