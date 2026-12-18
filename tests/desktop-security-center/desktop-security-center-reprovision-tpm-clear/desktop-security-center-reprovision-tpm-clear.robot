*** Settings ***
Documentation       Clear the TPM through a physical presence request from Ubuntu, unlock with the recovery key
...                 and repair hardware-backed encryption end to end from Security Center.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Request TPM Clear And Unlock With Recovery Key
    [Documentation]    Request a TPM clear from Ubuntu, approve the firmware prompt and unlock with the recovery key
    Wait For Guest Shell
    Run In Guest As Root    echo 5 > /sys/class/tpm/tpm0/ppi/request
    Reboot Guest
    Confirm Firmware TPM Prompt
    Boot With Recovery Key
    Log In To Desktop

Verify Pre-Repair Snapd State
    [Documentation]    Confirm snapd reports recovery status and requires reprovisioning
    Assert Storage Encrypted State    recovery    not-attempted    require-reprovision
    Assert Running System Check Issue    running-in-vm    proceed

Repair Disk Encryption In Security Center
    [Documentation]    Complete the Repair dialog flow and verify LUKS2 key rotation
    Complete Standard Repair

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot unlocks unattended via the new TPM keyslots
    Cold Reboot Repaired VM
