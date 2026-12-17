# nginx-http3

## Distribution switch notice

According to [Debian Wiki](https://wiki.debian.org/DebianReleases), Debian bookworm has reached its end-of-life date in July 2026. Therefore, since version v9.0.0, the project will switch to Debian trixie as the packaging environment.

## Features

- Based on latest [NGINX](https://github.com/nginx/nginx) mainline version
- Built with latest [OpenSSL](https://github.com/openssl/openssl) for native HTTP/3 & PQC support
- Zstandard support, powered by [zstd-nginx-module](https://github.com/tokers/zstd-nginx-module)
- Brotli support, powered by [ngx_brotli](https://github.com/google/ngx_brotli)
- MaxMind GeoIP2 support, powered by [ngx_http_geoip2_module](https://github.com/leev/ngx_http_geoip2_module)
- More flexible header control, powered by [ngx_headers_more](https://github.com/openresty/headers-more-nginx-module)

## Usage

Run following commands.

```bash
wget https://github.com/ononoki1/nginx-http3/releases/latest/download/nginx.deb
sudo apt install ./nginx.deb
```

## Recommended NGINX config

```nginx
error_log /var/log/nginx/error.log notice;
pcre_jit on;
pid /var/run/nginx.pid;
quic_bpf on;
user www-data;
worker_processes auto;
events {
  worker_connections 1024;
}
http {
  brotli on;
  brotli_comp_level 6;
  brotli_types text/plain text/css text/javascript text/markdown text/csv text/tab-separated-values text/vtt text/calendar text/x-c text/x-java-source text/x-python application/x-shellscript application/javascript application/json application/manifest+json application/ld+json application/yaml application/wasm application/xml text/xml application/xhtml+xml application/xslt+xml application/rss+xml application/atom+xml application/rdf+xml image/svg+xml image/bmp image/vnd.microsoft.icon image/x-icon font/ttf font/otf font/collection application/x-font-ttf application/vnd.ms-fontobject application/vnd.apple.mpegurl audio/x-mpegurl video/vnd.mpegurl;
  charset utf-8;
  charset_types text/plain text/css text/javascript text/markdown text/csv text/tab-separated-values text/vtt text/x-c text/x-java-source text/x-python application/x-shellscript;
  default_type application/octet-stream;
  gzip on;
  gzip_comp_level 6;
  gzip_types text/plain text/css text/javascript text/markdown text/csv text/tab-separated-values text/vtt text/calendar text/x-c text/x-java-source text/x-python application/x-shellscript application/javascript application/json application/manifest+json application/ld+json application/yaml application/wasm application/xml text/xml application/xhtml+xml application/xslt+xml application/rss+xml application/atom+xml application/rdf+xml image/svg+xml image/bmp image/vnd.microsoft.icon image/x-icon font/ttf font/otf font/collection application/x-font-ttf application/vnd.ms-fontobject application/vnd.apple.mpegurl audio/x-mpegurl video/vnd.mpegurl;
  gzip_vary on;
  http2 on;
  http3 on;
  more_clear_headers server;
  quic_gso on;
  resolver 9.9.9.10 149.112.112.10;
  sendfile on;
  server_tokens off;
  ssl_certificate /path/to/fullchain;
  ssl_certificate_key /path/to/key;
  ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305; # change ECDSA to RSA if you use RSA certificate
  ssl_protocols TLSv1.2 TLSv1.3;
  ssl_session_cache shared:TLS:10m;
  ssl_session_timeout 1d;
  ssl_trusted_certificate /etc/ssl/certs/ca-certificates.crt;
  tcp_nopush on;
  zstd on;
  zstd_comp_level 6;
  zstd_types text/plain text/css text/javascript text/markdown text/csv text/tab-separated-values text/vtt text/calendar text/x-c text/x-java-source text/x-python application/x-shellscript application/javascript application/json application/manifest+json application/ld+json application/yaml application/wasm application/xml text/xml application/xhtml+xml application/xslt+xml application/rss+xml application/atom+xml application/rdf+xml image/svg+xml image/bmp image/vnd.microsoft.icon image/x-icon font/ttf font/otf font/collection application/x-font-ttf application/vnd.ms-fontobject application/vnd.apple.mpegurl audio/x-mpegurl video/vnd.mpegurl;
  upstream proxy {
    server ip:port;
  }
  upstream php {
    server unix:/path/to/php/sock;
  }
  server {
    listen 80 reuseport;
    listen [::]:80 reuseport; # delete if ipv6 is unavailable
    return 444;
  }
  server {
    listen 443 reuseport ssl;
    listen [::]:443 reuseport ssl;
    listen 443 reuseport quic;
    listen [::]:443 reuseport quic;
    ssl_reject_handshake on;
  }
  server {
    listen 80;
    listen [::]:80;
    server_name example.com dynamic.example.com php.example.com www.example.com;
    return 308 https://$host$request_uri;
  }
  server { # example for static site
    listen 443;
    listen [::]:443;
    listen 443 quic;
    listen [::]:443 quic;
    server_name example.com;
    root /path/to/static/site;
    add_header Alt-Svc 'h3=":443"; ma=2592000' always;
    location ~* \.(?:css|m?js|wasm|jpe?g|jpe|jfif|png|gif|bmp|ico|svg|webp|avifs?|jxl|woff2?|ttf|otf|ttc|eot)$ {
      expires 1d; # change as you wish
    }
  }
  server { # example for dynamic site
    listen 443;
    listen [::]:443;
    listen 443 quic;
    listen [::]:443 quic;
    server_name dynamic.example.com;
    add_header Alt-Svc 'h3=":443"; ma=2592000' always;
    location / {
      proxy_pass http://proxy;
      proxy_set_header Host $host;
      proxy_set_header X-Forwarded-For $remote_addr;
      proxy_set_header X-Forwarded-Proto https;
    }
  }
  server { # example for dynamic site with php
    listen 443;
    listen [::]:443;
    listen 443 quic;
    listen [::]:443 quic;
    server_name php.example.com;
    root /path/to/php/site;
    index index.php;
    add_header Alt-Svc 'h3=":443"; ma=2592000' always;
    location ~ \.php$ {
      include fastcgi_params;
      fastcgi_param HTTP_PROXY '';
      fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
      fastcgi_pass php;
      try_files $fastcgi_script_name =404;
    }
  }
  server {
    listen 443;
    listen [::]:443;
    listen 443 quic;
    listen [::]:443 quic;
    server_name www.example.com;
    add_header Alt-Svc 'h3=":443"; ma=2592000' always;
    return 308 https://example.com$request_uri;
  }
}
```
