# Runbook

Пошаговая инструкция для нового Ubuntu/Debian-сервера с:

- лендинг
- `ocserv`
- Let's Encrypt, nginx, NAT, форвардинг, UFW, fail2ban
- SSH-доступом по ключу
- `ocservice` CLI, доступным только из VPN-подсети

Инструкция рассчитана на новый сервер.
Скрипты могут перезаписывать системные настройки nginx, UFW, fail2ban, SSH и `ocserv`,
поэтому не запускайте их на сервере с важной существующей конфигурацией без ручной проверки.

## 1. Что нужно подготовить

- DNS `A`-записи `для сайта` и `для VPN`, указывающие на IP сервера
- временный root-доступ, достаточный для установки пакетов
- публичный SSH-ключ, который будет добавлен в `/root/.ssh/authorized_keys`
- имя внешнего сетевого интерфейса, например `ens18`, `eth0`, `ens3`
- на локальной машине: `ssh`, `scp` и `expect` для первого запуска по паролю

Посмотреть имя интерфейса на сервере можно так:

```bash
ip route get 1.1.1.1
```

В строке ответа нужно имя интерфейса после `dev`.

Проверить DNS с локальной машины:

```bash
dig +short домен_для_лендинга
dig +short домен_для_vpn
```

Обе записи должны указывать на IP сервера.
Также до выпуска сертификата порт `80/tcp` должен быть доступен снаружи если включён файрвол.

## 2. Параметры

Можно взять пример:

```bash
cp scriptsConfig/vdska.env.example scriptsConfig/vdska.env
```

Минимально проверить и заполнить `vdska.env`:

```bash
SERVER_IP=""
SITE_DOMAIN=""
VPN_DOMAIN=""
CERTBOT_EMAIL=""

WAN_IFACE=""
VPN_PORT=""
VPN_SUBNET_CIDR=""
VPN_NETWORK=""
VPN_NETMASK=""
VPN_INTERFACE_PREFIX=""

ROOT_AUTHORIZED_KEY_PUB=""
ENABLE_SSH_KEY_ONLY=""

OCSERVICE_ALLOWED_FROM=""
```

`ROOT_AUTHORIZED_KEY_PUB` должен содержать сам публичный ключ, а не путь к файлу.
`INITIAL_SSH_PASSWORD` можно оставить пустым: тогда первый парольный запуск спросит пароль интерактивно.
Если нужно полностью неинтерактивное копирование на новый сервер, временно указать пароль в `vdska.env`,
выполнить первый деплой, затем удалить значение.

`ENABLE_SSH_KEY_ONLY` оставьте `no` до тех пор, пока не проверите вход по ключу в отдельной новой SSH-сессии.

## 3. Первый запуск с локальной машины, если на сервере пока только парольный root-доступ

На локальной машине заполнить `vdska.env` по образцу и заполнить `ROOT_AUTHORIZED_KEY_PUB`.

Затем запустить:

```bash
./scriptsConfig/00_push_and_run_with_password.sh ./scriptsConfig/vdska.env
```

Скрипт спросит начальный SSH-пароль, скопирует `scriptsConfig` в `/root/vdska`
и запустит на сервере `./0_deploy_all.sh ./vdska.env`.
Пароль не записывается в `vdska.env` и не должен храниться в репозитории.
Если в `vdska.env` задан `INITIAL_SSH_PASSWORD`, скрипт использует его и не задаёт интерактивный вопрос.

Важно: первый парольный запуск отключает проверку ключа SSH-хоста, чтобы упростить развёртывание на новом сервере.
Используйте его только если уверены в IP-адресе сервера и запускаете команду из доверенной сети.

После успешного запуска проверить вход по ключу и включить SSH-доступ только по ключу:

```bash
ssh -i <SSH_PRIVATE_KEY_PATH> root@<SERVER_IP> 'echo KEY_LOGIN_OK && hostname'
ssh -i <SSH_PRIVATE_KEY_PATH> root@<SERVER_IP> 'cd /root/vdska && ./11_finalize_ssh_hardening.sh ./vdska.env'
```

## 4. Запуск на самом сервере, если `scriptsConfig` уже скопирован и SSH-доступ уже настроен

Этот пункт нужен не вместо пункта 3, а как альтернатива ему: использовать его надо только
если каталог `scriptsConfig` уже находится на сервере и можно вручную выполнить команды прямо на сервере.

Запуск всех безопасных шагов:

```bash
cd /root/vdska
./0_deploy_all.sh ./vdska.env
```

Скрипт выполняет:

1. установку пакетов, nginx и лендинга на HTTP
2. выпуск сертификата Let's Encrypt для `SITE_DOMAIN` и `VPN_DOMAIN`
3. настройку `ocserv`
4. перевод nginx на HTTPS
5. включение IP-форвардинга, NAT и UFW
6. настройку fail2ban
7. добавление root SSH-ключа
8. установку `ocservice`
9. проверочные тесты

SSH-режим только по ключу не включается по умолчанию. Это сделано намеренно:
сначала нужно проверить отдельную новую SSH-сессию по ключу.

## 5. Проверка перед отключением пароля SSH

С локальной машины:

```bash
ssh -i <SSH_PRIVATE_KEY_PATH> \
  -o BatchMode=yes \
  -o PasswordAuthentication=no \
  root@<SERVER_IP> 'echo KEY_LOGIN_OK && hostname'
```

Если вход успешен, на сервере включить SSH-доступ только по ключу:

```bash
cd /root/vdska
./11_finalize_ssh_hardening.sh ./vdska.env
```

После этого проверить:

```bash
ssh -i <SSH_PRIVATE_KEY_PATH> root@<SERVER_IP> 'echo SSH_KEY_ONLY_OK && whoami'
```

Ожидается `root`.
Парольный вход должен завершаться `Permission denied (publickey)`.

## 6. Ручной запуск по шагам

Каждый безопасный этап можно запускать отдельно:

```bash
./1_prepare_server.sh ./vdska.env
./2_issue_certificates.sh ./vdska.env
./3_configure_ocserv.sh ./vdska.env
./4_configure_nginx_https.sh ./vdska.env
./5_configure_network_firewall.sh ./vdska.env
./6_configure_fail2ban.sh ./vdska.env
./7_configure_root_ssh_key.sh ./vdska.env
./9_install_ocservice.sh ./vdska.env
./10_smoke_test.sh ./vdska.env
```

`./8_enable_ssh_key_only.sh` и `./11_finalize_ssh_hardening.sh` запускать только
после успешной проверки root-входа по ключу:

```bash
./11_finalize_ssh_hardening.sh ./vdska.env
```

## 7. Итоговые файлы на сервере

Основные файлы, которые создаёт комплект:

```text
/var/www/<SITE_DOMAIN>/index.html
/etc/nginx/sites-available/<SITE_DOMAIN>.conf
/etc/ocserv/ocserv.conf
/etc/ocserv/ocpasswd
/etc/ocserv/config-per-user/
/etc/sysctl.d/99-ocserv-forward.conf
/etc/default/ufw
/etc/ufw/before.rules
/etc/fail2ban/jail.local
/etc/letsencrypt/renewal-hooks/deploy/reload-nginx-ocserv.sh
/root/.ssh/authorized_keys
/etc/ssh/sshd_config.d/60-ssh-key-only.conf
/home/ocservice/.ssh/authorized_keys
/home/ocservice/bin/ocservice/ocservice.conf
/usr/local/bin/ocpasswd-ocservice
/usr/local/bin/ocservice
/etc/sudoers.d/ocservice
```

Образцы этих файлов находятся в:

```text
vdska/files/landing.index.html
vdska/files/nginx-http.conf.tpl
vdska/files/nginx-https.conf.tpl
vdska/files/ocserv.conf.tpl
vdska/files/99-ocserv-forward.conf
vdska/files/fail2ban-jail.local.tpl
vdska/files/reload-nginx-ocserv.sh
vdska/files/60-ssh-key-only.conf
vdska/files/ocpasswd-ocservice
vdska/files/ocservice.conf.tpl
vdska/files/ocservice.sudoers.tpl
```

## 8. Проверки после развёртывания

На сервере:

```bash
systemctl status nginx ocserv fail2ban --no-pager -l
ss -lntup | grep -E ':(22|80|443|4443)\b'
ufw status verbose
sysctl net.ipv4.ip_forward
iptables -t nat -vnL POSTROUTING
```

С любой машины:

```bash
curl -I http://devopsintapki.ru
curl -Ik https://devopsintapki.ru
curl -vk https://kvn.devopsintapki.ru:4443
```

Для своих доменов замените `devopsintapki.ru`, `kvn.devopsintapki.ru` и порт `4443` на значения из `vdska.env`.

Ожидания:

- HTTP на `devopsintapki.ru` отдаёт перенаправление на HTTPS после шага 4
- HTTPS-лендинг открывается с валидным сертификатом
- `ocserv` слушает `4443/tcp`
- `net.ipv4.ip_forward = 1`
- в NAT есть MASQUERADE для `10.10.0.0/24` через внешний интерфейс.

## 9. VPN-пользователи

Если в `vdska.env` оставлено `CREATE_TEST_USERS="yes"`, скрипт создаст двух тестовых пользователей из:

```bash
TEST_USER_1="vpn-user-1"
TEST_USER_2="vpn-user-2"
```

Пароли будут сохранены на сервере:

```text
/root/ocserv-test-users.txt
```

Эти пользователи предназначены для первичной проверки.
Для обычной эксплуатации создавайте пользователей через `ocservice`.

Нового пользователя можно добавить вручную:

```bash
ocpasswd -c /etc/ocserv/ocpasswd <username>
```

## 10. ocservice

`ocservice` устанавливается под отдельного пользователя `ocservice`.

Ограничение входа задаётся в:

```text
/home/ocservice/.ssh/authorized_keys
```

Строка должна начинаться с:

```text
from="10.10.0.0/24",no-agent-forwarding,no-port-forwarding,no-X11-forwarding
```

Публичная SSH-проверка снаружи VPN должна завершаться отказом:

```bash
ssh -i <SSH_PRIVATE_KEY_PATH> ocservice@IP 'echo SHOULD_NOT_LOGIN_PUBLIC'
```

Проверка с сервера:

```bash
sudo -iu ocservice bash -lc 'sudo /usr/bin/occtl show status | sed -n "1,20p"'
```

Для этой проверки в `/etc/ocserv/ocserv.conf` должен быть включён `use-occtl = true`
шаблон `vdska/files/ocserv.conf.tpl` уже содержит эту настройку.

## 11. Если что-то пошло не так

Скрипты делают бэкапы изменяемых файлов в:

```text
/root/backups/<timestamp>-vdska/
```

Основные логи:

```bash
journalctl -u nginx -n 100 --no-pager
journalctl -u ocserv -n 100 --no-pager
journalctl -u fail2ban -n 100 --no-pager
certbot certificates
nginx -t
sshd -t
```

Частые причины проблем:

- DNS-записи ещё не указывают на сервер
- порт `80/tcp` закрыт, и Let's Encrypt не может проверить домен
- неверно указан внешний интерфейс `WAN_IFACE`
- вместо публичного SSH-ключа в `ROOT_AUTHORIZED_KEY_PUB` остался пример
- SSH-доступ только по ключу включён до проверки новой сессии по ключу
- VPN-порт закрыт в файрвол провайдера

Больше практических материалов по DevOps, Linux, VPN, инфраструктуре и автоматизации — в Telegram-канале автора:
**[Подписаться на Telegram-канал DevOpsInTapki](https://t.me/devopsintapki)**
