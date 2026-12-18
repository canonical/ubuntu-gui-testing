*** Settings ***
Documentation       Disable the TPM endorsement hierarchy at runtime, remediate tpm-device-disabled
...                 via Enable and clear TPM on restart + OVMF F12 confirmation and complete Repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Replace TPM And Disable Endorsement Hierarchy
    [Documentation]    Boot on a replaced TPM with recovery key and disable endorsement hierarchy
    Replace Host TPM And Unlock With Recovery Key
    Wait For Guest Shell
    Run In Guest As Root    tpm2_hierarchycontrol -C e ehEnable clear
    SSHLibrary.Close All Connections

Enable And Clear Disabled TPM Via Firmware Request
    [Documentation]    Queue Enable and clear TPM on restart in Repair and approve OVMF F12 prompt
    ${boot_id}=    Get Guest Boot ID
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue
    ...    tpm-device-disabled    enable-and-clear-tpm-via-firmware    reboot-to-fw-settings
    Wait For Repair Text    TPM is disabled
    Open Solution    Enable and clear TPM on restart
    Accept Clear TPM Risk And Apply Solution    Enable and clear TPM on restart
    Take Restart Solution
    Confirm Repair Power Action
    Confirm Firmware TPM Prompt
    Boot With Recovery Key
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Complete Repair And Cold Reboot
    [Documentation]    Complete Repair on the re-enabled TPM and verify unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM
