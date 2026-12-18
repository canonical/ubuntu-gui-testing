*** Settings ***
Documentation       Evict SRK and set foreign TPM owner hierarchy authorization, verify initial
...                 reprovision fails cleanly preserving the recovery key, then request a TPM clear and repair.

Resource            ${CURDIR}/../common/firmware.resource
Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Take Foreign TPM Owner Auth And Boot With Recovery Key
    [Documentation]    Evict SRK, set owner hierarchy authorization and unlock reboot with recovery key
    Wait For Guest Shell
    Run In Guest As Root    tpm2_evictcontrol -C o -c 0x81000001 && tpm2_changeauth -c owner ownerpass
    SSHLibrary.Close All Connections
    Reboot Guest
    Boot With Recovery Key
    Log In To Desktop

Verify Foreign Owner Hierarchy Rolls Back Reprovision Attempt
    [Documentation]    Attempt Repair with owned hierarchy and verify clean failure and preserved recovery key
    Assert Storage Encrypted State    recovery    not-attempted    require-reprovision
    ${baseline}=    Record Snap Changes Baseline
    Open Disk Encryption Page
    Start Repair
    Ignore Virtual Machine Warning
    Save New Recovery Key    /home/ubuntu/owned-attempt-key.txt
    Confirm Repair
    Wait For Repair Text    Something went wrong
    Match Text    Disk encryption needs repair    30
    Confirm Repair Rollback Preserves Original Key
    ...    ${baseline}    TPM_RH_OWNER    /home/ubuntu/owned-attempt-key.txt

Request Owned TPM Clear And Repair End To End
    [Documentation]    Request a clear of the owned TPM from Ubuntu, unlock with recovery key and complete Repair
    Close Security Center
    Wait For Guest Shell
    Run In Guest As Root    echo 5 > /sys/class/tpm/tpm0/ppi/request
    Reboot Guest
    Confirm Firmware TPM Prompt
    Boot With Recovery Key
    Log In To Desktop
    Complete Standard Repair

Cold Reboot Without Recovery Key
    [Documentation]    Verify cold boot unlocks unattended via the new TPM keyslots
    Cold Reboot Repaired VM
