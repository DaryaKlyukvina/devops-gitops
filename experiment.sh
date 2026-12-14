set -eu
mkdir proof
docker compose config -q
docker compose up -d
sudo systemctl start ssh
ssh-keygen -q -t ed25519 -N '' -f /tmp/demo_key
mkdir -p ~/.ssh
cat /tmp/demo_key.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
ssh -i /tmp/demo_key -o StrictHostKeyChecking=accept-new -o ExitOnForwardFailure=yes -fN -L 127.0.0.1:13300:127.0.0.1:3000 -L 127.0.0.1:19090:127.0.0.1:9090 localhost
sleep 25
python setup.py
{ uname -sr; nproc; docker compose ps; sudo ss -tlpn | grep -E ':(13300|19090|3000|9090|18080|9100) '; } | tee proof/services.txt
sleep 60
sample(){
 { date -u; python metrics.py; docker stats --no-stream monitoring-demo; } | tee proof/$1.txt
}
curl -fsS localhost:9090/api/v1/targets | jq '.data.activeTargets[]|[.labels.job,.health,.lastError]' >proof/before.txt
sample idle
bash load.sh
sleep 90
sample busy
sleep 115
sample end
docker compose stop node-exporter
sleep 48
curl -fsS localhost:9090/api/v1/targets | jq '.data.activeTargets[]|[.labels.job,.health,.lastError]' >proof/error.txt
python capture.py failure
docker compose start node-exporter
sleep 45
sample recovery
python capture.py recovery
docker compose down
docker compose up -d
sleep 40
python capture.py persisted
