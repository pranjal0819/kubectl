#!/bin/sh
set -e

# Quoted heredocs ('EOF') write their content verbatim: no variable expansion,
# and no backslash-escape processing (dash's echo would turn "\033" into a raw byte).

# Make sure the fish config directory exists before appending to it
mkdir -p ~/.config/fish

# Append prompt customization to .bashrc
cat >> ~/.bashrc <<'EOF'
export PS1="\[\e]0;\u@\h: \w\a\]${debian_chroot:+($debian_chroot)}\[\033[01;33m\]\u\[\033[00m\]@\[\033[01;31m\]$SERVER\[\033[00m\]~\[\033[01;32m\]$NAMESPACE\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ "
EOF

# Append aliases to .bashrc
cat >> ~/.bashrc <<'EOF'

alias auth="aws configure sso --use-device-code --no-browser"
alias kubectl="kubectl --namespace=$NAMESPACE"
alias helm="helm --namespace=$NAMESPACE"
alias khelp="cat < ~/.kube_help"
alias kall="kubectl get all -A"
alias kjob="kubectl get job"
alias kpod="kubectl get pod"
alias ktop="kubectl top pod"
alias kdesc="kubectl describe pod"
alias kexec="kubectl exec -it"
alias klogs="kubectl logs -f"
alias kdeljob="kubectl delete job"
alias kdelpod="kubectl delete pod"
alias kcount="kubectl get pods -A --field-selector=status.phase=Running --no-headers | wc -l"
EOF

# Append functions for deleting pods and jobs to .bashrc
# - an empty pattern would match (and delete) everything, so require one
# - grep -E so "pod1|pod2" is an alternation, as documented in khelp
# - xargs -r so nothing runs when no name matches
cat >> ~/.bashrc <<'EOF'

delete_pods() {
    [ -n "$1" ] || { echo 'usage: kdelpods "pod1|pod2"' >&2; return 1; }
    kubectl get pods --no-headers -o custom-columns=":metadata.name" | grep -E "$1" | xargs -r kubectl delete --namespace="$NAMESPACE" pod
}
alias kdelpods="delete_pods"

delete_jobs() {
    [ -n "$1" ] || { echo 'usage: kdeljobs "job1|job2"' >&2; return 1; }
    kubectl get jobs --no-headers -o custom-columns=":metadata.name" | grep -E "$1" | xargs -r kubectl delete --namespace="$NAMESPACE" job
}
alias kdeljobs="delete_jobs"
EOF

# Append prompt customization to config.fish
cat >> ~/.config/fish/config.fish <<'EOF'

function fish_prompt
    set_color yellow
    echo -n (whoami)
    set_color normal
    echo -n "@"
    set_color red
    echo -n $SERVER
    set_color normal
    echo -n "~"
    set_color green
    echo -n $NAMESPACE
    set_color normal
    echo -n ":"
    set_color blue
    echo -n (prompt_pwd)
    set_color normal
    echo -n "\$ "
end
EOF

# Append aliases to config.fish
cat >> ~/.config/fish/config.fish <<'EOF'

alias auth "aws configure sso --use-device-code --no-browser"
alias kubectl "kubectl --namespace=$NAMESPACE"
alias helm "helm --namespace=$NAMESPACE"
alias khelp "cat < ~/.kube_help"
alias kall "kubectl get all -A"
alias kjob "kubectl get job"
alias kpod "kubectl get pod"
alias ktop "kubectl top pod"
alias kdesc "kubectl describe pod"
alias kexec "kubectl exec -it"
alias klogs "kubectl logs -f"
alias kdeljob "kubectl delete job"
alias kdelpod "kubectl delete pod"
alias kcount "kubectl get pods -A --field-selector=status.phase=Running --no-headers | wc -l"
EOF

# Append functions for deleting pods and jobs to config.fish (same safeguards as above)
cat >> ~/.config/fish/config.fish <<'EOF'

function delete_pods
    if test -z "$argv[1]"
        echo 'usage: kdelpods "pod1|pod2"' >&2
        return 1
    end
    kubectl get pods --no-headers -o custom-columns=":metadata.name" | grep -E "$argv[1]" | xargs -r kubectl delete --namespace=$NAMESPACE pod
end
alias kdelpods "delete_pods"

function delete_jobs
    if test -z "$argv[1]"
        echo 'usage: kdeljobs "job1|job2"' >&2
        return 1
    end
    kubectl get jobs --no-headers -o custom-columns=":metadata.name" | grep -E "$argv[1]" | xargs -r kubectl delete --namespace=$NAMESPACE job
end
alias kdeljobs "delete_jobs"
EOF
