FROM ubuntu

# Build arguments
ARG USER="user"
ARG PASS="ubuntu"
# https://github.com/helm/helm/releases
ARG HELM_VERSION="v4.3.3"
# https://dl.k8s.io/release/stable.txt
ARG KUBECTL_VERSION="v1.38.0"
ARG TARGETPLATFORM

# Set environment variables
ENV HOME=/home/$USER PATH=$PATH:/home/$USER NAMESPACE=core SERVER=cat

# Update and install necessary packages
RUN apt-get update -qq && apt-get install -y curl unzip vim fish sudo less jq && \
    rm -rf /var/lib/apt/lists/*

# Create group and user
# Create a system group "$USER"
# Create a system user "$USER" with a home directory and set the shell to /bin/bash
# Set the password for the "$USER" user
# Add the "$USER" user to the sudo group
RUN groupadd --system $USER && \
    useradd --system --create-home --home-dir /home/$USER --shell /bin/bash --gid $USER $USER && \
    echo "$USER:$PASS" | chpasswd && \
    usermod --append --groups sudo $USER

# Set the working directory to the user's home directory
WORKDIR $HOME

# Download, verify and install kubectl, Helm, and AWS CLI for the target platform (arm64 or amd64).
# Done in a single RUN so the downloaded archives never end up in an image layer.
RUN set -eu; \
    case "$TARGETPLATFORM" in \
      linux/arm64) ARCH=arm64; AWS_ARCH=aarch64 ;; \
      *)           ARCH=amd64; AWS_ARCH=x86_64 ;; \
    esac; \
    curl -fsSLO "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$ARCH/kubectl"; \
    curl -fsSLO "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$ARCH/kubectl.sha256"; \
    echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check; \
    install -m 0755 kubectl /usr/local/bin/kubectl; \
    curl -fsSLO "https://get.helm.sh/helm-$HELM_VERSION-linux-$ARCH.tar.gz"; \
    curl -fsSLO "https://get.helm.sh/helm-$HELM_VERSION-linux-$ARCH.tar.gz.sha256sum"; \
    sha256sum --check "helm-$HELM_VERSION-linux-$ARCH.tar.gz.sha256sum"; \
    tar -xzf "helm-$HELM_VERSION-linux-$ARCH.tar.gz"; \
    install -m 0755 "linux-$ARCH/helm" /usr/local/bin/helm; \
    curl -fsSL -o awscliv2.zip "https://awscli.amazonaws.com/awscli-exe-linux-$AWS_ARCH.zip"; \
    unzip -q awscliv2.zip; \
    aws/install; \
    rm -rf aws awscliv2.zip kubectl kubectl.sha256 helm-*.tar.gz helm-*.sha256sum "linux-$ARCH"

# Switch to the newly created user
USER $USER

# Copy all files from the host to the container's home directory
COPY --chown=$USER:$USER . $HOME

# Run bash_script.sh (sets up the bash/fish prompt, aliases and functions), then delete it
RUN sh ./bash_script.sh && rm -f bash_script.sh

# Set the default shell to fish when starting the container
CMD ["/bin/fish"]
