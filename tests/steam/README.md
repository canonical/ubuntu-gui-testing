# Steam smoke tests

## Running locally

### Set up the base VM once

With KVM/libvirt, OVMF, `virt-install` and `virt-viewer` available, adjust the ISO
path if needed and run as your regular user:

```bash
ISO="$HOME/Downloads/ubuntu-26.04.1-desktop-amd64.iso"
mkdir -p "$HOME/ugt-vms"
virt-install --connect qemu:///session --name ubuntu-26.04 \
  --machine q35 --memory 4096 --vcpus 2 \
  --disk "path=$HOME/ugt-vms/ubuntu-26.04.qcow2,size=25,format=qcow2,bus=virtio" \
  --boot uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=yes,firmware.feature1.name=enrolled-keys,firmware.feature1.enabled=yes \
  --network user --graphics spice --autoconsole graphical \
  --osinfo detect=on,require=off --cdrom "$ISO"
```

In the VM window, install Ubuntu on the virtual disk without encryption. Use
`ubuntu` for both the username and password. Automatic login is optional.
Reboot into the installed desktop and finish the welcome screen. If the window
closes during reboot, reopen it with `virt-viewer --connect qemu:///session ubuntu-26.04`.
Leave Steam uninstalled on the base VM and ensure the guest can reach the Snap
Store and the Steam update servers.

Shut down the VM and wait for it to power off:

```bash
virsh --connect qemu:///session shutdown ubuntu-26.04
```

Once the state is `shut off`, run either test below.

### Run a smoke test

With KVM/libvirt, OVMF, swtpm, `uv` and `yarf` set up, run from the repo root:

```bash
uv run --project runner ubuntu-gui-testing-runner \
  --suite tests/steam --test steam-basic \
  --source-domain ubuntu-26.04 \
  --pool-dir "$HOME/ugt-pool"
```

For the sign-in window test, replace `--test steam-basic` with `--test steam-launch`.
Run the cases separately so each starts with a fresh clone of the base VM.

### Watch the test

While the test is running, run this in another terminal with TigerVNC's
`vncviewer` installed. It connects read-only if exactly one session VM is running:

```bash
vm=$(virsh --connect qemu:///session list --state-running --name |
  awk 'NF { name = $0; count++ } END { if (count == 1) print name }')
if [ -n "$vm" ]; then
  display=$(virsh --connect qemu:///session vncdisplay "$vm") &&
    vncviewer -ViewOnly -Shared "$display"
else
  echo "Expected exactly one running VM."
fi
```

### Delete a stale test VM

List the VMs, then set `VM` to the exact stale `ugt-...` name. Do not select
the base VM (`ubuntu-26.04`) or any VM used as a base for other tests.

```bash
virsh --connect qemu:///session list --all
```

If the VM is still running, shut it down. If it is stuck, replace `shutdown`
with `destroy` to force it off.

```bash
virsh --connect qemu:///session shutdown vm_name
```

Once it is `shut off`, confirm `vda` is the stale test VM's disk, then delete the
VM, its disk, and its firmware and TPM state:

```bash
virsh --connect qemu:///session undefine vm_name --nvram --tpm --storage vda
```
