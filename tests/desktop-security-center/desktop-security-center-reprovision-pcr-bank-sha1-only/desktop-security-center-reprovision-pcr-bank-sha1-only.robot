*** Settings ***
Documentation       Configure swtpm with only the SHA-1 PCR bank active, remediate no-suitable-pcr-bank
...                 by enabling SHA-256 in OVMF firmware settings and complete Repair end to end.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Configure SHA1-Only TPM Bank And Boot With Recovery Key
    [Documentation]    Restrict active_pcr_banks to SHA-1 via virt-xml and unlock boot with recovery key
    Force Off VM
    Replace VM TPM
    Edit VM Hardware    --edit    --tpm    backend.active_pcr_banks.sha256=off,backend.active_pcr_banks.sha1=on
    Start VM And Unlock With Recovery Key

Remediate Missing SHA256 Bank Via Firmware Settings
    [Documentation]    Follow Enable PCR banks manually into OVMF TCG2 Configuration and enable SHA-256
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    no-suitable-pcr-bank    reboot-to-fw-settings    contact-oem
    Wait For Repair Text    Try the solution below or contact IT support
    Open Solution    Enable PCR banks manually
    Apply Solution    Continue
    Confirm Repair Power Action
    Wait For Firmware Front Page
    Enable SHA256 PCR Bank In Firmware
    Boot With Recovery Key
    Log In To Desktop

Complete Repair And Verify Cold Reboot
    [Documentation]    Complete Repair against the enabled SHA-256 bank and cold-reboot cleanly
    Complete Standard Repair
    Close Security Center
    Shut Down VM Cleanly
    Edit VM Hardware    --edit    --tpm    xpath0.delete=./backend/active_pcr_banks
    Start VM And Reconnect Display
    Log In To Desktop
    Assert Storage Encrypted State    active    not-attempted
