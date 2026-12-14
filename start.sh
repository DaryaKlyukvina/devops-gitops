docker version
k3d version
kubectl version --client
k3d cluster create devops15 --servers 1 --agents 0 \
  --image rancher/k3s:v1.35.9-k3s1 \
  --api-port 127.0.0.1:6550 \
  --k3s-arg '--disable=traefik@server:0' \
  --k3s-arg '--disable=servicelb@server:0' \
  --wait --timeout 180s
kubectl config use-context k3d-devops15
kubectl version
kubectl get nodes
kubectl get pods -n kube-system
docker pull nginx:1.31.10-alpine
k3d image import nginx:1.31.10-alpine -c devops15
curl --fail --location \
  https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.1/manifests/install.yaml \
  -o /tmp/devops15-argocd.yaml
kubectl config current-context
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts \
  -f /tmp/devops15-argocd.yaml
kubectl wait --for=condition=Established \
  crd/applications.argoproj.io --timeout=120s
kubectl -n argocd patch cm argocd-cm --type merge -p '{"data":{"timeout.reconciliation":"20s","timeout.reconciliation.jitter":"0s"}}'
kubectl create ns devops-demo
kubectl -n devops-demo apply --dry-run=server -f k8s/
kubectl -n devops-demo apply -f k8s/
kubectl -n devops-demo rollout status deployment/demo-web --timeout=180s
kubectl -n devops-demo get deploy,rs,pods,svc -o wide
kubectl -n devops-demo get endpointslice \
  -l kubernetes.io/service-name=demo-web
kubectl apply -f argocd/application.yml
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd port-forward svc/argocd-server 8443:443 >/tmp/port &
K='kubectl -n devops-demo'
status(){ kubectl -n argocd get app demo-web -o jsonpath='{.status.sync.revision} {.status.sync.status} {.status.health.status}'; }
observe(){
 sha=$(git -C app rev-parse HEAD)
 for n in {1..70}; do
  s=$(status)
  if [[ "$s" == "$sha Synced Healthy" ]]; then break; fi
  sleep 5
 done
 [[ "$s" == "$sha Synced Healthy" ]]
 $K rollout status deploy/demo-web --timeout=150s
 {
 echo "$s"
 $K get deploy,rs,pods,svc
 $K get endpointslice -l kubernetes.io/service-name=demo-web
 $K exec deploy/demo-web -- wget -qO- http://demo-web/
 } | tee proof/$1.txt
 python capture.py "$1"
}
git -C app config user.name 'github-actions[bot]'
git -C app config user.email '41898282+github-actions[bot]@users.noreply.github.com'
observe initial
kubectl -n argocd get pods >proof/argo.txt
sed -i 's/"1.0.0"/"1.1.0"/' app/k8s/deployment.yml
git -C app commit -am 'Release version 1.1.0'
git -C app push origin HEAD:main
observe release
{
 status; echo
 $K scale deploy/demo-web --replicas=1
 for n in {1..40}; do
  date -u +%T
  $K get deploy
  if [[ $($K get deploy demo-web -o jsonpath='{.spec.replicas} {.status.readyReplicas}') == '2 2' ]];then break;fi
  sleep 2
 done
 sleep 12
 status; echo
 $K get deploy,pods
} | tee proof/heal.txt
sed -i 's/nginx:1.31.10-alpine/nginx:devops-nonexistent-15/' app/k8s/deployment.yml
git -C app commit -am 'Exercise: reproduce image pull failure'
git -C app push origin HEAD:main
rollback(){
 git -C app revert --no-edit HEAD
 git -C app push origin HEAD:main
}
trap rollback EXIT
for n in {1..45}; do
 if $K get pods | grep -q ImagePullBackOff; then break; fi
 sleep 4
done
{ status; echo; $K get pods; $K get events --sort-by=.lastTimestamp |grep -E 'Failed|BackOff'; } | tee proof/failure.txt
python capture.py failure
trap - EXIT
rollback
observe restored
