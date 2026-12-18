*** Settings ***
Documentation       Enter OVMF setup and exit via Continue so the OS boots in the same firmware session,
...                 verify tpm-pcr-unusable offers Restart, restart through it and complete Repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Boot Through Firmware Continue On Replaced TPM
    [Documentation]    Replace swtpm, reboot to OVMF setup and exit via Continue
    Replace Host TPM And Unlock With Recovery Key
    Reboot Guest To Firmware Setup
    Exit Firmware Setup Via Continue
    Boot With Recovery Key
    Log In To Desktop

Remediate Unusable PCR Via Restart
    [Documentation]    Verify tpm-pcr-unusable offers Restart, then restart into a clean session
    ${boot_id}=    Get Guest Boot ID
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    tpm-pcr-unusable    reboot    contact-oem
    Wait For Repair Text    There is an issue with this computer's firmware.
    Open Solution    Solution 1: Restart
    Apply Solution    Continue
    Wait For Repair Text    Restart now
    Confirm Repair Power Action
    Boot With Recovery Key
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Complete Repair After Clean Reboot
    [Documentation]    Complete Repair on the fresh firmware session and verify unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM
