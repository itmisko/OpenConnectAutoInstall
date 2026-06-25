server {
    listen 80;
    listen [::]:80;
    server_name ${SITE_DOMAIN};

    root ${LANDING_ROOT};
    index index.html;

    location /.well-known/acme-challenge/ {
        allow all;
        try_files $uri =404;
    }

    location / {
        try_files $uri $uri/ /index.html;
    }
}
