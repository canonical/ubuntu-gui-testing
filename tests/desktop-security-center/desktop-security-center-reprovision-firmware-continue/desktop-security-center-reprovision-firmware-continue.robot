*** Settings ***
Documentation       Enter OVMF setup and exit via Continue so the OS boots in the same firmware session,
...                 verify tpm-pcr-unusable blocks unsafe proceed, then reboot cleanly and complete Repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Boot Through Firmware Continue On Replaced TPM
    [Documentation]    Replace swtpm, reboot to OVMF setup and exit via Continue
    Replace Host TPM And Unlock With Recovery Key
    Reboot Guest To Firmware Setup
    Exit Firmware Setup Via Continue
    Boot With Recovery Key
    Log In To Desktop

Verify Unusable PCR Blocks Proceed And Reboot
    [Documentation]    Confirm tpm-pcr-unusable shows unavailable panel, then reboot into a clean session
    ${boot_id}=    Get Guest Boot ID
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    tpm-pcr-unusable    contact-oem
    Wait For Repair Text    Hardware-backed encryption could not be repaired
    Match Text    There is an issue with this computer's firmware.    15
    ${has_proceed}=    Run Keyword And Return Status    Match Text    Ignore and continue    1
    Should Not Be True    ${has_proceed}
    Close Repair Dialog With Escape
    Match Text    Disk encryption needs repair    30
    Close Security Center
    Reboot Guest
    Boot With Recovery Key
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Complete Repair After Clean Reboot
    [Documentation]    Complete Repair on the fresh firmware session and verify unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM
