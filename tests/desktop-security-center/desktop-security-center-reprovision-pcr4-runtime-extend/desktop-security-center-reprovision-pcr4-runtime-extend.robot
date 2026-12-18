*** Settings ***
Documentation       Extend PCR 4 at runtime so the TCG event log no longer replays to the PCR value,
...                 restart to firmware settings, reset from the firmware front page and complete Repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Variables ***
${PCR4_DIGEST}      0000000000000000000000000000000000000000000000000000000000000001


*** Test Cases ***
Replace TPM And Extend PCR 4 At Runtime
    [Documentation]    Boot on a replaced TPM with recovery key and extend SHA-256 PCR 4
    Replace Host TPM And Unlock With Recovery Key
    Wait For Guest Shell
    Run In Guest As Root    tpm2_pcrextend 4:sha256=${PCR4_DIGEST}
    SSHLibrary.Close All Connections

Restart To Firmware Settings And Reset Cleanly
    [Documentation]    Follow Enable PCR banks manually to OVMF setup and choose Reset
    ${boot_id}=    Get Guest Boot ID
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    no-suitable-pcr-bank    reboot-to-fw-settings    contact-oem
    Wait For Repair Text    Try the solution below or contact IT support
    Open Solution    Enable PCR banks manually
    Apply Solution    Continue
    Confirm Repair Power Action
    Reset System From Firmware Front Page
    Boot With Recovery Key
    Wait For New Guest Boot    ${boot_id}
    Log In To Desktop

Complete Repair And Cold Reboot
    [Documentation]    Complete Repair on the fresh PCR session and verify unattended cold boot
    Complete Standard Repair
    Cold Reboot Repaired VM
