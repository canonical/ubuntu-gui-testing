*** Settings ***
Documentation       Downgrade the virtual TPM to legacy TPM 1.2 (tpm-tis), boot with the recovery key
...                 and verify Repair reports missing TPM 2.0 hardware without altering keys.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Configure Legacy TPM v1 And Boot With Recovery Key
    [Documentation]    Switch the domain TPM device to version 1.2 and unlock boot with the recovery key
    Force Off VM
    Replace VM TPM
    Edit VM Hardware    --edit    --tpm    model=tpm-tis,backend.version=1.2
    Start VM And Unlock With Recovery Key

Verify Legacy TPM v1 Blocks Repair Safely
    [Documentation]    Confirm no-suitable-tpm2-device is reported and no reprovision change is started
    Verify Unrepairable Issue Preserves State    no-suitable-tpm2-device    required security hardware
