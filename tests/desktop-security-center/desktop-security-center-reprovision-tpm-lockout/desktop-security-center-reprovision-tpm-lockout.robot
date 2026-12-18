*** Settings ***
Documentation       Trigger TPM dictionary-attack lockout, remediate tpm-device-lockout-locked-out
...                 via Clear TPM on restart + OVMF F12 confirmation and complete Repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Replace TPM And Trigger Dictionary Lockout
    [Documentation]    Boot on a replaced TPM with recovery key and trigger DA lockout
    Replace Host TPM And Unlock With Recovery Key
    Wait For Guest Shell
    Run In Guest As Root
    ...    tpm2_dictionarylockout -s -n 1 -t 1 -l 300 -p "" && (tpm2_dictionarylockout --clear-lockout -p notthepass || true)
    SSHLibrary.Close All Connections

Clear Locked Out TPM Via Firmware Request
    [Documentation]    Queue Clear TPM on restart in Repair and approve OVMF F12 prompt
    ${boot_id}=    Get Guest Boot ID
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue
    ...    tpm-device-lockout-locked-out
    ...    clear-tpm-via-firmware
    ...    enable-and-clear-tpm-via-firmware
    ...    reboot-to-fw-settings
    Wait For Repair Text    TPM is currently locked
    Open Solution    Solution 1: Clear TPM on restart
    Accept Clear TPM Risk And Apply Solution    Clear TPM on restart
    Take Restart Solution
    Confirm Repair Power Action
    Confirm Firmware TPM Prompt
    Boot With Recovery Key
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Complete Repair And Cold Reboot
    [Documentation]    Complete Repair on the cleared TPM and verify unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM
