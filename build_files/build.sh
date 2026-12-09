#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Require signatures for brassite
jq '.transports.docker["ghcr.io/thogul/brassite"] = [{
      "type": "sigstoreSigned",
      "keyPath": "/etc/pki/containers/brassite.pub",
      "signedIdentity": {"type": "matchRepository"}
    }]' /etc/containers/policy.json > /tmp/policy.json
mv /tmp/policy.json /etc/containers/policy.json

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1

# this installs a package from fedora repos
dnf5 install -y tmux

### Enpass
# /opt is a symlink to /var/opt on atomic images; the RPM needs the target to exist
mkdir -p /var/opt

curl -fsSLo /etc/yum.repos.d/enpass-yum.repo https://yum.enpass.io/enpass-yum.repo
dnf5 install -y enpass

# Move Enpass into /usr so it's part of the image.
# /opt/enpass is recreated as a symlink at boot by tmpfiles.d (see system_files)
mv /var/opt/enpass /usr/lib/enpass

# The RPM ships no /usr/bin entry, so add one
ln -sf /usr/lib/enpass/Enpass /usr/bin/enpass

# Make the menu entry independent of /opt
sed -i 's|/opt/enpass|/usr/lib/enpass|g' /usr/share/applications/enpass.desktop

# Don't leave the Enpass repo enabled on the final system
sed -i 's/^enabled=1/enabled=0/' /etc/yum.repos.d/enpass-yum.repo

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
# dnf5 -y copr disable ublue-os/staging

#### Example for enabling a System Unit File

systemctl enable podman.socket
