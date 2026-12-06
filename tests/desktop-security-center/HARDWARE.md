# TPM-FDE Repair: Physical Hardware Verification Sheet

The automated `Desktop-Security-Center-Reprovision-*` VM suites exercise all
TPM-FDE repair states, firmware physical
presence transitions, PCR bank profiles, Secure Boot states, pre-OS chains,
authentication transitions, and mid-repair power-cut rollbacks that QEMU, OVMF,
and `swtpm` can construct cleanly.

This run sheet covers only the checks that structurally require physical
silicon or OEM UEFI firmware before promoting a Security Center or `snapd`
release.

## Structural VM Limits and Install-Time-Only Checks

1. **PPI S5 shutdown (`shutdown` / `shutdown-required`):** OVMF answers every
   TCG Physical Presence operation with a warm reset (`reboot-required`), never
   an S5 power-off transition.
2. **Enable-only PPI (`enable-tpm-via-firmware`, PPI operation 2):** OVMF
   exposes PPI operations 5 (clear) and 14 (enable + clear) only, never
   operation 2 without clearing.
3. **Vendor UEFI setup and physical PPI prompts:** OEM BIOS setup navigation,
   vendor-specific Secure Boot "Deployed Mode" toggles, and vendor physical
   presence confirmation screens differ across hardware vendors.
4. **Missing TCG event log (`measured-boot`):** OVMF `Tcg2Dxe` always publishes
   an ACPI TCG2 measurement log whenever a TPM 2.0 device is attached.
5. **Host and SPI security checks (`no-kernel-iommu`, `contact-os-vendor`,
   `insufficient-dma-protection`, `absolute-present`,
   `no-hardware-root-of-trust`):** QEMU sets the SMBIOS Type 0 virtual-machine
   characteristics bit even when CPU hypervisor CPUID leaves are hidden, so
   `systemd-detect-virt` still classifies the guest as a VM and `secboot` stops
   host-security evaluation at `running-in-vm`. SPI-flash Absolute Persistence
   modules, firmware `DMA Protection Disabled` events, and Intel Boot Guard /
   AMD PSB roots of trust likewise require physical hardware.
6. **Install-time-only checks (`tpm-hierarchies-owned`,
   `insufficient-tpm-storage`, `clear-tpm`, `clear-tpm-simple`):** `snapd`'s
   running-system check calls `secboot.PostinstallCheck`, which sets
   `PostInstallChecks` (`secboot/efi/preinstall/checks.go:210-211`) and
   intentionally skips hierarchy-ownership and NV-storage preinstall checks on
   already-installed systems. Foreign owner hierarchy authorization is still
   covered end-to-end at reprovision time by
   `Desktop-Security-Center-Reprovision-Tpm-Hierarchies-Owned`.
7. **Missing saved `tpm-lockout-auth` file on `ubuntu-save`:** Deleting
   `/var/lib/snapd/save/device/fde/tpm-lockout-auth` triggers
   `require-reprovision`, and `snapd`'s `tpmProvision(TPMPartialReprovision)`
   reads `tpm-lockout-auth` from disk before querying the TPM—so `fde-reprovision`
   currently aborts with `ENOENT` even after clearing the TPM in UEFI firmware.
   `Desktop-Security-Center-Reprovision-Missing-Lockout-Auth` verifies that the
   degraded recommendation is surfaced and that the failed attempt rolls back
   cleanly while preserving unattended TPM unlock and the original recovery key.

## Preconditions

- One disposable physical PC with discrete or firmware TPM 2.0, UEFI Secure
  Boot enabled in Deployed Mode, and Ubuntu 26.04 desktop installed with
  hardware-backed disk encryption (`ubuntu-data-enc` and `ubuntu-save-enc`).
- Record `snap version`, `dpkg-query -W snapd`, `snap list
  desktop-security-center`, and `snap connections desktop-security-center`
  (`snapd-control`, `snap-fde-control`, and `shutdown` connected).
- Store the initial recovery key on a separate machine and keep recovery keys
  off camera when recording.

## Verification Rows

| # | Action | Expected Behavior | Evidence to Record |
| --- | --- | --- | --- |
| 1 | Open Security Center -> **Disk encryption** on the healthy bare-metal system. | Reports **Hardware-backed encryption is enabled** with no repair banner and **no** `running-in-vm` warning. | Screenshot and `sudo snap debug api /v2/system-info/storage-encrypted`. |
| 2 | Disable the TPM in OEM firmware setup (without clearing if the BIOS separates enable/disable from clear). Boot with the recovery key and click **Start repair...**. | Shows **This computer's TPM is disabled.** (or **missing TPM 2.0** if the BIOS hides ACPI `MSFT0101`). Take **Enable TPM on restart** (`enable-tpm-via-firmware`) if offered, or **Enable and clear TPM on restart**. Record whether the firmware requests **Restart is required.** (`reboot`) or **Power off is required.** (`shutdown-required` -> **Power off now**), approve the OEM PPI screen, and complete Repair. | Issue `kind` and `actions`, OEM PPI prompt text, power action (`reboot` vs `shutdown`), `fde-reprovision` change ID, and unattended next boot. |
| 3 | Switch OEM Secure Boot out of Deployed Mode (e.g., Audit/Setup Mode or Custom non-deployed mode if supported by vendor BIOS), boot with the recovery key, and click **Start repair...**. | Shows **Secure boot is disabled in this computer or is not set in deployed mode.** with **Enable secure boot manually** (`reboot-to-fw-settings`). Restore Deployed Mode in BIOS and verify unattended boot or complete Repair. | OEM Secure Boot mode name, dialog screenshot, and post-remediation boot status. |
| 4 | Boot once with `intel_iommu=off` (Intel) or `amd_iommu=off` (AMD) appended to the kernel command line after clearing TPM in BIOS, unlock with the recovery key, and click **Start repair...**. | Shows **This computer is missing a required security feature (IOMMU).** (`no-kernel-iommu`) with **Enable IOMMU manually** while hiding `contact-os-vendor` in the UI. Reboot normally without the kernel argument and complete Repair. | Dialog screenshot and `sudo snap debug api '/v2/systems?running=true'` output showing `no-kernel-iommu` and `contact-os-vendor`. |

## Pass Criteria

- Every completed Repair finishes with `fde-reprovision` status `Done`.
- Subsequent cold boot unlocks unattended without prompting for the recovery
  key.
- `cryptsetup open --test-passphrase` on `ubuntu-data-enc` and
  `ubuntu-save-enc` accepts the newly saved recovery key and rejects the
  previous recovery key.
