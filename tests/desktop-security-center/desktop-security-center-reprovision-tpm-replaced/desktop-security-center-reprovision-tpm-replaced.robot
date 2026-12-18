*** Settings ***
Documentation       Replace the clone's swtpm state on the host, unlock with the recovery key
...                 and repair hardware-backed encryption end to end from Security Center.

Resource            ${CURDIR}/../desktop-security-center.resource

Suite Setup         Require Libvirt VM

Test Tags           robot:exit-on-failure    requires-libvirt    # robocop: off=tag-with-reserved-word


*** Test Cases ***
Replace Host TPM And Unlock With Recovery Key
    [Documentation]    Cold-replace swtpm, boot with the recovery key and log in
    Replace Host TPM And Unlock With Recovery Key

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
