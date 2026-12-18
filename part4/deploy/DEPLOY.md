# Deploying the web app on AWS EC2

The Django app runs on a small Ubuntu server in the same AWS region as the
RDS database. nginx sits in front with one shared username and password, so
scanners cannot reach the demo sign-in. RDS accepts the server through its
security group and is never opened to the internet. The nightly pipeline
keeps running on the Mac.

Time: about 45-60 minutes. Cost: a t3.micro is a few dollars a month (free
tier if eligible). Remove everything after grading (section 8).

## 1. Launch the server (AWS console, region us-east-1)

1. EC2 → **Launch instance**.
2. Name: `pm-web`. AMI: **Ubuntu Server 24.04 LTS** (Django 6 needs Python 3.12, which this AMI has).
3. Instance type: **t3.micro** (or t2.micro on the free tier).
4. Key pair: **Create new key pair** `pm-web-key`, type RSA, format `.pem`. Save the file (e.g. `~/Downloads/pm-web-key.pem`).
5. Network settings → **Edit**:
   - VPC: the **same VPC as the RDS instance** (RDS console → pm-ods → Connectivity & security shows it; usually the default VPC).
   - Auto-assign public IP: **Enable**.
   - Create security group `pm-web-sg` with two inbound rules:
     - SSH, port 22, source **My IP**
     - HTTP, port 80, source **Anywhere (0.0.0.0/0)**
6. **Launch instance**. When it is _Running_, note its **Public IPv4 address** and **Public IPv4 DNS**.

## 2. Let the server reach RDS (and only the server)

1. EC2 → Security groups → **pm-ods-sg** (the RDS group) → **Edit inbound rules** → **Add rule**.
2. Type **MySQL/Aurora** (3306), Source **Custom** → choose the security group **pm-web-sg**.
3. Save. Do not add 0.0.0.0/0.

## 3. Connect and install

On the Mac:

```bash
chmod 400 ~/Downloads/pm-web-key.pem
ssh -i ~/Downloads/pm-web-key.pem ubuntu@<public IPv4>
```

On the server:

```bash
sudo apt update
sudo apt install -y python3-venv nginx apache2-utils git
git clone https://github.com/Siddharth-16/property-maintenance.git ~/dms-project
cd ~/dms-project
python3 -m venv .venv
.venv/bin/pip install -r part4/deploy/requirements-web.txt
```

## 4. Settings and secrets (only on the server)

```bash
sudo cp part4/deploy/pm-web.env.example /etc/pm-web.env
sudo nano /etc/pm-web.env
```

Fill in the two database passwords, a new secret key (generate it with
`python3 -c "import secrets; print(secrets.token_urlsafe(50))"`) and
`DJANGO_ALLOWED_HOSTS=<public IPv4>,<public IPv4 DNS>`. Save with Ctrl+O, Enter, Ctrl+X. If a password contains
`$`, a space or a quote, wrap it in single quotes ('...'). Then:

```bash
sudo chown root:root /etc/pm-web.env
sudo chmod 600 /etc/pm-web.env
```

Check that Django can reach RDS:

```bash
cd ~/dms-project/part4/webapp
sudo bash -c 'set -a; . /etc/pm-web.env; set +a; /home/ubuntu/dms-project/.venv/bin/python manage.py check'
```

Expected: `System check identified no issues (2 silenced).` An "Access denied"
means a wrong password; a timeout means step 2 is missing.

## 5. Run the app as a service (gunicorn)

```bash
sudo cp ~/dms-project/part4/deploy/pm-web.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now pm-web
sudo systemctl status pm-web --no-pager
```

Expected: `active (running)`. Logs: `sudo journalctl -u pm-web -n 50`.

## 6. nginx with the shared password

Choose a username and password for the professor (for example `professor`):

```bash
sudo htpasswd -c /etc/nginx/pm-web.htpasswd professor
sudo cp ~/dms-project/part4/deploy/nginx-pm-web.conf /etc/nginx/sites-available/pm-web
sudo ln -sf /etc/nginx/sites-available/pm-web /etc/nginx/sites-enabled/pm-web
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

## 7. Check from the Mac

1. Open `http://<public IPv4>/` in a browser.
2. The browser asks for a username and password; enter the ones from step 6.
3. The **Demo sign-in** page appears. Sign in as a tenant, submit a request,
   switch to the coordinator and check the request is listed.

Put in the report appendix (not in GitHub): the address, the username and the password.

Updating after a new commit:

```bash
cd ~/dms-project && git pull && sudo systemctl restart pm-web
```

## 8. After grading: remove everything

1. EC2 → Instances → pm-web → **Terminate**.
2. pm-ods-sg → delete the inbound rule that allows pm-web-sg.
3. EC2 → Security groups → delete **pm-web-sg**; Key pairs → delete **pm-web-key**.
