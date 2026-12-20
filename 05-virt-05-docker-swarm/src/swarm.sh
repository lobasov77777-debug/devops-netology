#!/usr/bin/env bash
set -euo pipefail
phase=$1
manager=$2
a=$3
b=$4
install_cmd='sudo apt-get update -qq && sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker.io git >/tmp/lab-install.log && sudo systemctl enable --now docker'
if [[ $phase == monitor ]]; then
  sudo apt-get update -qq
  sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible >/tmp/ansible-install.log
  ansible-playbook -i inventory.yml site.yml 2>&1 | tee ansible.log
  exit
fi
ssh ubuntu@"$a" "$install_cmd" & p1=$!
ssh ubuntu@"$b" "$install_cmd" & p2=$!
bash -c "$install_cmd"
wait "$p1"
wait "$p2"
sudo docker swarm init --advertise-addr "$manager" >/dev/null
for ip in "$a" "$b"; do
  sudo docker swarm join-token -q worker | ssh ubuntu@"$ip" "read -r t; sudo docker swarm join --token \"\$t\" $manager:2377"
done
sudo docker node ls
git clone -q https://github.com/lobasov77777-debug/shvirtd-example-python.git project
git -C project checkout -q 7ef5014e1921da5698c786ca25c15fd597835b5a
git -C project rev-parse HEAD
ssh ubuntu@"$b" 'sudo docker pull mysql:8 >/tmp/mysql.log' & pull=$!
sudo docker build -f project/Dockerfile.python -t practice-web:swarm project >build.log 2>&1 || { tail -15 build.log; exit 1; }
sudo docker save practice-web:swarm | ssh ubuntu@"$a" 'sudo docker load'
wait "$pull"
export MYSQL_PASSWORD=$(openssl rand -hex 18)
export MYSQL_ROOT_PASSWORD=$(openssl rand -hex 18)
sudo --preserve-env=MYSQL_PASSWORD,MYSQL_ROOT_PASSWORD docker stack deploy --resolve-image never -c app.yml practice
unset MYSQL_PASSWORD MYSQL_ROOT_PASSWORD
for i in {1..60}; do
  if curl -fsS -H 'X-Real-IP: 127.0.0.1' http://127.0.0.1:8090/ > response.txt 2>/dev/null; then break; fi
  sleep 4
done
sudo docker stack services practice
sudo docker stack ps practice --filter desired-state=running
cat response.txt
echo
curl -fsS http://127.0.0.1:8090/requests
echo
