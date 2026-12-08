kcheck() {
  ctx=$(kubectl config current-context 2>/dev/null)
  case "$ctx" in
    kind-*) echo "OK: context is $ctx" ;;
    *) echo "STOP: context is '$ctx', not a kind cluster" ;;
  esac
}
