*** Settings ***
Documentation       Remove the virtual TPM device completely, boot with the recovery key and verify
...                 Repair reports missing TPM 2.0 hardware with no unsafe action or key change.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Remove Virtual TPM And Boot With Recovery Key
    [Documentation]    Detach the TPM device via virt-xml and unlock boot with the recovery key
    Force Off VM
    Edit VM Hardware    --remove-device    --tpm    all
    Start VM And Unlock With Recovery Key

Verify Missing TPM Blocks Repair Safely
    [Documentation]    Confirm no-suitable-tpm2-device is shown as unrepairable and original key remains valid
    Verify Unrepairable Issue Preserves State    no-suitable-tpm2-device    required security hardware
