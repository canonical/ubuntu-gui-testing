*** Settings ***
Documentation       Disable Secure Boot in UEFI NVRAM, verify Repair reports
...                 invalid-secure-boot-mode, re-enable Secure Boot via firmware and complete Repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Disable Secure Boot In Firmware And Replace Host TPM
    [Documentation]    Clear SecureBootEnable in NVRAM, replace swtpm and boot with recovery key
    Force Off VM
    Replace VM TPM
    Edit VM Firmware Vars    --set-false    SecureBootEnable
    Start VM And Unlock With Recovery Key

Re-Enable Secure Boot Via Repair Firmware Guidance
    [Documentation]    Verify invalid-secure-boot-mode is shown, restart to firmware settings and re-enable Secure Boot
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Assert Active Repair Check Issue    invalid-secure-boot-mode    reboot-to-fw-settings
    Wait For Repair Text    Secure boot is disabled in this computer
    Open Solution    Enable secure boot manually
    Apply Solution    Continue
    Confirm Repair Power Action
    Wait For Firmware Front Page
    Toggle Secure Boot
    Boot With Recovery Key
    Log In To Desktop

Complete Repair And Verify Secure Boot Enabled
    [Documentation]    Complete Repair and confirm SecureBoot is enabled after cold reboot
    Complete Standard Repair
    Cold Reboot Repaired VM
    Wait For Guest Shell
    ${sb_state}=    Run In Guest    mokutil --sb-state
    Should Contain    ${sb_state}    SecureBoot enabled
    SSHLibrary.Close All Connections
