# Лабораторная работа 3 - Cloud Platforms

**Студент:** Голиков Иван  
**Предмет:** ПО Облачных платформ

## Задача

Развернуть инфраструктуру в облаке Selectel с помощью Terraform и настроить приложение с помощью Ansible.

Выбранная конфигурация: 2 прерываемые ВМ - `webapp` (todo app) и `database` (MySQL).

## Архитектура

```
Internet
   |
   | (floating IP)          (floating IP)
   |                              |
[webapp VM]  <-- private net --> [database VM]
antonaleks/101-todo-app          mysql:5.7
port 80                          port 3306
```

ВМ находятся в одной приватной подсети `10.0.1.0/24`. Todo app подключается к MySQL по приватному IP базы данных. Обе ВМ имеют публичный Floating IP для доступа извне (webapp - для браузера, database - для SSH-отладки).

## Terraform

### Ресурсы

| Ресурс | Описание |
|--------|----------|
| `openstack_compute_keypair_v2` | SSH-ключ для доступа к ВМ |
| `openstack_networking_network_v2` | Приватная сеть `lab3-network` |
| `openstack_networking_subnet_v2` | Подсеть `10.0.1.0/24` |
| `openstack_networking_router_v2` | Роутер с выходом в интернет |
| `openstack_compute_flavor_v2` | Flavor: 1 vCPU, 2 GB RAM |
| `openstack_blockstorage_volume_v3` x2 | Загружаемые диски 10 GB HDD (basic.ru-7a) |
| `openstack_compute_instance_v2` x2 | Прерываемые ВМ (тег `preemptible`) |
| `openstack_networking_floatingip_v2` x2 | Публичные IP-адреса |
| `local_file` | Генерация `ansible/inventory.ini` |

### Параметры ВМ

- Образ: Ubuntu 22.04 LTS 64-bit
- Зона: `ru-7a` (единственная зона для прерываемых ВМ)
- Диск: 10 GB, тип `basic.ru-7a`
- Flavor: 1 CPU, 2 GB RAM

### Безопасность

Чувствительные данные (логин, пароль, tenant_id, domain_name) хранятся только в `terraform.tfvars`, который исключен из репозитория через `.gitignore`. В репозитории присутствует только шаблон `terraform.tfvars.example`.

### Запуск

```bash
cd terraform

# Скопировать шаблон и заполнить реальными данными
cp terraform.tfvars.example terraform.tfvars
# Отредактировать terraform.tfvars

terraform init
terraform plan
terraform apply
```

После `terraform apply` автоматически генерируется файл `ansible/inventory.ini`.

## Ansible

### Структура

```
ansible/
  ansible.cfg           - конфиг (host_key_checking=False)
  playbook.yml          - основной плейбук
  inventory.ini         - генерируется Terraform (gitignored)
  group_vars/
    all.yml             - общие переменные (ansible_user, ssh key)
  docker-install/       - роль: установка Docker
  docker-service/       - роль: запуск docker-compose сервиса
    vars/
      database.yml      - конфиг MySQL контейнера
      webapp.yml        - конфиг todo app контейнера
    templates/
      docker-compose.yml.j2
```

### Плейбук

Плейбук состоит из трех play:
1. Установка Docker на все хосты (`docker-install`)
2. Запуск MySQL на хосте `database` (`docker-service` + `database.yml`)
3. Запуск todo app на хосте `webapp` (`docker-service` + `webapp.yml`)

Приватный IP базы данных передается из inventory как host-переменная `private_database_ip` и подставляется в конфиг todo app через Jinja2-шаблон.

### Запуск

```bash
cd ansible
ansible-playbook playbook.yml
```

## Скриншоты

### 1. Вывод terraform apply

![terraform apply](screenshots/01_terraform_apply.png)

Вывод команды `terraform apply` - создание 2 ВМ, сети, роутера, floating IP и генерация inventory.ini.

### 2. ВМ в консоли Selectel

![Selectel VMs](screenshots/02_selectel_vms.png)

Список виртуальных машин в консоли Selectel с публичными IP-адресами.

### 3. Вывод ansible-playbook

![ansible-playbook](screenshots/03_ansible_playbook.png)

Вывод команды `ansible-playbook playbook.yml` - установка Docker и запуск контейнеров.

### 4. Todo приложение в браузере

![Todo app](screenshots/04_todo_app.png)

Todo app доступен по публичному IP webapp ВМ на порту 80.

## Вывод

С помощью Terraform была автоматически развернута инфраструктура из 2 прерываемых ВМ в облаке Selectel (OpenStack). Ansible обеспечил установку Docker и запуск todo app + MySQL через docker-compose. Все чувствительные данные исключены из репозитория.
